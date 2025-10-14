import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:telugu_bible_app/screens/auth/auth_controller.dart';
import 'package:get_storage/get_storage.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final box = GetStorage();
    final controller = Get.find<AuthController>();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withOpacity(0.5),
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
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Get.toNamed('/settings'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset('assets/login.png'),
            const SizedBox(height: 12),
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
            Obx(() => controller.isLoading.value ? CircularProgressIndicator() : FilledButton.icon(
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('Login'),
                  onPressed: () async {
                    if (emailCtrl.text.trim().isNotEmpty &&
                        passCtrl.text.trim().isNotEmpty) {
                      await controller.handleAdminSignIn(
                          emailCtrl.text.trim(), passCtrl.text.trim());
                      if (controller.isLoggedIn.value == true && controller.isAdmin) {
                        box.write('is_admin', true);
                        box.write('is_logged_in', true);
                        Get.snackbar('Success', 'Logged in as admin',
                            snackPosition: SnackPosition.BOTTOM);
                      }
                    } else {
                      Get.snackbar('Denied', 'Invalid admin credentials',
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
