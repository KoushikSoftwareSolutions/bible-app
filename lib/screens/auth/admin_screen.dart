import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:telugu_bible_app/screens/auth/auth_controller.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthController>();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withAlpha((0.5 * 255).round()),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Login'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        // Settings removed temporarily
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset('assets/login.png'),
            // const SizedBox(height: 8),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: deco('Email'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: deco('Password'),
            ),
            const SizedBox(height: 12),
            Obx(() => controller.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    icon: const Icon(Icons.admin_panel_settings),
                    label: const Text('Login'),
                    onPressed: () async {
                      if (emailCtrl.text.trim().isNotEmpty &&
                          passCtrl.text.trim().isNotEmpty) {
                        await controller.handleAdminSignIn(
                            emailCtrl.text.trim(), passCtrl.text.trim());
                      } else {
                        Get.snackbar('Invalid Input',
                            'Please enter both email and password',
                            snackPosition: SnackPosition.BOTTOM);
                      }
                    },
                  ))
          ],
        ),
      ),
    );
  }
}
