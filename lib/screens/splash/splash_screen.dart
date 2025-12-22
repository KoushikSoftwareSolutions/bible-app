import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = Get.find<AuthService>();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      // Wait for AuthService initialization (reads persisted flags)
      await _authService.waitForInitialization();

      // Small delay for UX so splash is visible briefly
      await Future.delayed(const Duration(milliseconds: 350));

      // Decide where to navigate
      if (_authService.isUserAdmin) {
        Get.offAllNamed('/books');
      } else if (_authService.isUserLoggedIn) {
        Get.offAllNamed('/books');
      } else {
        // Default to phone login
        Get.offAllNamed('/login/user');
      }
    } catch (e) {
      // On error, go to login
      debugPrint('Splash navigation error: $e');
      Get.offAllNamed('/login/user');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF3e2901),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Simple logo/title for splash
            Image.asset('assets/logo.png', width: 120, height: 120),
            const SizedBox(height: 16),
            Text('Telugu Bible Dictionary',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            const SizedBox(
                width: 24, height: 24, child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
