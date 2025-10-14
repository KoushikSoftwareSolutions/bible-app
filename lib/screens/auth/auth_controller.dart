import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  final isLoading = false.obs;
  final error = RxnString();

  // Check if user is already logged in
  RxBool get isLoggedIn => _authService.isLoggedIn;
  bool get isAdmin => _authService.isAdmin.value;

  // Handle admin sign in
  Future<void> handleAdminSignIn(String email, String password) async {
    try {
      isLoading.value = true;
      error.value = null;

      final success = await _authService.signInAdmin(email, password);
      if (success) {

        Get.offAllNamed('/books');
      } else {
        error.value = 'Not authorized as admin';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  // Handle regular user sign in
  Future<void> handleUserSignIn(String phoneNumber) async {
    try {
      isLoading.value = true;
      error.value = null;

      await _authService.signInUser(phoneNumber);
      Get.offAllNamed('/books');
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      isLoading.value = true;
      error.value = null;

      if (isAdmin) {
        await _authService.signOutAdmin();
        debugPrint('Admin signed out');
      } else {
        await _authService.signOutUser();
      }
      Get.offAllNamed('/auth');
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}
