import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';

class AuthController extends GetxController {
  late final AuthService _authService;
  final isLoading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    _authService = Get.find<AuthService>();
  }

  // Check if user is already logged in
  RxBool get isLoggedIn => _authService.isLoggedIn;
  bool get isAdmin => _authService.isAdmin.value;

  // Handle admin sign in
  Future<void> handleAdminSignIn(String email, String password) async {
    try {
      isLoading.value = true;
      error.value = null;

      // Wait for AuthService to be initialized
      await _authService.waitForInitialization();

      // Validate inputs
      if (email.trim().isEmpty) {
        throw 'Please enter your email address';
      }
      if (password.trim().isEmpty) {
        throw 'Please enter your password';
      }

      final success = await _authService.signInAdmin(email.trim(), password);
      if (success) {
        Get.snackbar(
          'Success',
          'Welcome back, Admin!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Get.theme.colorScheme.primary,
          colorText: Get.theme.colorScheme.onPrimary,
        );
        Get.offAllNamed('/books');
      } else {
        throw 'Authentication failed. Please try again.';
      }
    } catch (e) {
      error.value = e.toString();
      Get.snackbar(
        'Login Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Handle regular user sign in
  Future<void> handleUserSignIn(String phoneNumber) async {
    try {
      isLoading.value = true;
      error.value = null;

      // Wait for AuthService to be initialized
      await _authService.waitForInitialization();

      // Validate phone number
      if (phoneNumber.trim().isEmpty) {
        throw 'Please enter your phone number';
      }

      await _authService.signInUser(phoneNumber.trim());
      Get.snackbar(
        'Welcome!',
        'You have successfully logged in',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.primary,
        colorText: Get.theme.colorScheme.onPrimary,
      );
      Get.offAllNamed('/books');
    } catch (e) {
      error.value = e.toString();
      Get.snackbar(
        'Login Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      isLoading.value = true;
      error.value = null;

      // Wait for AuthService to be initialized
      await _authService.waitForInitialization();

      if (isAdmin) {
        await _authService.signOutAdmin();
        debugPrint('Admin signed out');
        Get.snackbar(
          'Signed Out',
          'You have been signed out successfully',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        await _authService.signOutUser();
        Get.snackbar(
          'Signed Out',
          'You have been signed out successfully',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      Get.offAllNamed('/auth');
    } catch (e) {
      error.value = e.toString();
      Get.snackbar(
        'Sign Out Failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Clear error
  void clearError() {
    error.value = null;
  }
}
