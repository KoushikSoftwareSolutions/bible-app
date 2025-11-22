import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter/foundation.dart';

class AuthService extends GetxService {
  // Dependencies
  final _auth = FirebaseAuth.instance;
  final _storage = GetStorage();
  final _firestore = FirebaseFirestore.instance;

  // Observable states
  final isLoggedIn = false.obs;
  final isAdmin = false.obs;
  final currentUser = Rxn<User>();
  final _isInitialized = false.obs;

  // Constructor - automatically initialize
  AuthService() {
    _initialize();
  }

  // Initialize the service
  Future<void> _initialize() async {
    // Listen to Firebase Auth state changes.
    // Note: regular users are phone-only and persisted in GetStorage —
    // do not clear those local flags just because there is no Firebase user.
    _auth.authStateChanges().listen((User? user) async {
      currentUser.value = user;
      if (user != null) {
        // User is signed in with Firebase Auth (likely an admin)
        await _checkAdminStatus(user.uid);
      } else {
        // No Firebase user present. Respect persisted local state
        // so regular (phone-only) users remain logged in across app restarts.
        final storedLoggedIn = _storage.read('is_logged_in') ?? false;
        final storedIsAdmin = _storage.read('is_admin') ?? false;
        isLoggedIn.value = storedLoggedIn;
        isAdmin.value = storedIsAdmin;
      }
    });

    // Check existing login state from storage
    final isLoggedInValue = _storage.read('is_logged_in') ?? false;
    final isAdminValue = _storage.read('is_admin') ?? false;

    isLoggedIn.value = isLoggedInValue;
    isAdmin.value = isAdminValue;

    // If user is already signed in with Firebase Auth, verify admin status
    if (_auth.currentUser != null) {
      currentUser.value = _auth.currentUser;
      await _checkAdminStatus(_auth.currentUser!.uid);
    }

    _isInitialized.value = true;
  }

  // Check if user has admin privileges
  Future<void> _checkAdminStatus(String uid) async {
    try {
      final userDoc = await _firestore.collection('admins').doc(uid).get();

      if (userDoc.exists) {
        isAdmin.value = true;
        isLoggedIn.value = true;
        await _storage.write('is_admin', true);
        await _storage.write('is_logged_in', true);
      } else {
        isAdmin.value = false;
        isLoggedIn.value = false;
        await _storage.remove('is_admin');
        await _storage.remove('is_logged_in');
      }
    } catch (e) {
      debugPrint('Error checking admin status: $e');
      isAdmin.value = false;
      isLoggedIn.value = false;
    }
  }

  // Admin email sign in
  Future<bool> signInAdmin(String email, String password) async {
    try {
      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Check if user has admin role in Firestore
        final userDoc = await _firestore
            .collection('admins')
            .doc(userCredential.user!.uid)
            .get();

        if (userDoc.exists) {
          // Store admin state
          await _storage.write('is_admin', true);
          await _storage.write('is_logged_in', true);
          isAdmin.value = true;
          isLoggedIn.value = true;
          currentUser.value = userCredential.user;
          return true;
        } else {
          // Not an admin, sign out
          await _auth.signOut();
          throw 'User is not authorized as admin';
        }
      }
      return false;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw 'No admin found with this email';
      } else if (e.code == 'wrong-password') {
        throw 'Wrong password';
      } else if (e.code == 'invalid-email') {
        throw 'Invalid email address';
      } else if (e.code == 'user-disabled') {
        throw 'This admin account has been disabled';
      } else if (e.code == 'too-many-requests') {
        throw 'Too many failed attempts. Please try again later';
      } else {
        throw e.message ?? 'Authentication failed';
      }
    } catch (e) {
      rethrow;
    }
  }

  // Admin sign out
  Future<void> signOutAdmin() async {
    try {
      await _auth.signOut();
      await _storage.remove('is_admin');
      await _storage.remove('is_logged_in');
      isAdmin.value = false;
      isLoggedIn.value = false;
      currentUser.value = null;
    } catch (e) {
      rethrow;
    }
  }

  // Regular user phone sign in
  Future<void> signInUser(String phoneNumber) async {
    try {
      // Validate phone number
      if (phoneNumber.isEmpty || phoneNumber.length < 10) {
        throw 'Please enter a valid phone number';
      }

      // Check if user already exists
      final existingUserQuery = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: phoneNumber)
          .limit(1)
          .get();

      if (existingUserQuery.docs.isNotEmpty) {
        // Update lastLogin for existing user
        await _firestore
            .collection('users')
            .doc(existingUserQuery.docs.first.id)
            .update({
          'lastLogin': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new user document
        await _firestore.collection('users').add({
          'phoneNumber': phoneNumber,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });
      }

      // Set local state
      await _storage.write('phone_number', phoneNumber);
      await _storage.write('is_logged_in', true);
      await _storage.write('is_admin', false);

      isLoggedIn.value = true;
      isAdmin.value = false;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw 'Permission denied. Please check your Firestore rules.';
      } else if (e.code == 'unavailable') {
        throw 'Service temporarily unavailable. Please try again.';
      } else {
        throw 'Failed to save user data: ${e.message}';
      }
    } catch (e) {
      rethrow;
    }
  }

  // Regular user sign out
  Future<void> signOutUser() async {
    try {
      await _storage.remove('phone_number');
      await _storage.remove('is_logged_in');
      await _storage.remove('is_admin');
      isLoggedIn.value = false;
      isAdmin.value = false;
      currentUser.value = null;
    } catch (e) {
      rethrow;
    }
  }

  // Get logged in state
  bool get isUserLoggedIn => isLoggedIn.value;

  // Get admin state
  bool get isUserAdmin => isAdmin.value;

  // Get current user phone
  String? get currentUserPhone => _storage.read('phone_number');

  // Get current Firebase user
  User? get firebaseUser => currentUser.value;

  // Check if service is initialized
  bool get isInitialized => _isInitialized.value;

  // Wait for initialization to complete
  Future<void> waitForInitialization() async {
    while (!_isInitialized.value) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }
}
