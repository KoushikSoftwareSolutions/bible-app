import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class AuthService extends GetxService {
  // Dependencies
  final _auth = FirebaseAuth.instance;
  final _storage = GetStorage();
  final _firestore = FirebaseFirestore.instance;

  // Observable states
  final isLoggedIn = false.obs;
  final isAdmin = false.obs;

  // Initialize the service
  Future<AuthService> init() async {
    // Check existing login state
    final isLoggedInValue = _storage.read('is_logged_in') ?? false;
    isLoggedIn.value = isLoggedInValue;

    // Check if admin
    final isAdminValue = _storage.read('is_admin') ?? false;
    isAdmin.value = isAdminValue;

    return this;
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
          return true;
        } else {
          // Not an admin, sign out
          await _auth.signOut();
        }
      }
      return false;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw 'No admin found with this email';
      } else if (e.code == 'wrong-password') {
        throw 'Wrong password';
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
      await _storage.remove('is_admin');
      await _storage.remove('is_logged_in');
      isAdmin.value = false;
      isLoggedIn.value = false;
    } catch (e) {
      rethrow;
    }
  }

  // Regular user phone sign in
  Future<void> signInUser(String phoneNumber) async {
    try {
      // Store in Firestore
      await _firestore.collection('users').add({
        'phoneNumber': phoneNumber,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp()
      });

      // Set local state
      await _storage.write('phone_number', phoneNumber);
      await _storage.write('is_logged_in', true);
      await _storage.write('is_admin', false);

      isLoggedIn.value = true;
      isAdmin.value = false;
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
}
