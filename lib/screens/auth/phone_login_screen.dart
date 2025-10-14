import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:telugu_bible_app/screens/auth/auth_controller.dart';

class PhoneLoginScreen extends StatelessWidget {
  const PhoneLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthController>();
    final storage = GetStorage();
    final phoneCtrl = TextEditingController();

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
        title: const Text('Login'),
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
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset('assets/login.png'),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: deco('Enter phone number'),
            ),
            const SizedBox(height: 12),
            Obx(() => controller.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    icon: const Icon(Icons.login),
                    label: const Text('Login with Phone'),
                    onPressed: () async {
                      final phone = phoneCtrl.text.trim();
                      if (phone.isEmpty || phone.length < 10) {
                        Get.snackbar(
                            'Invalid', 'Please enter a valid phone number',
                            snackPosition: SnackPosition.BOTTOM);
                        return;
                      }
                      try {
                        await controller.handleUserSignIn(phone);
                        storage.write('user_phone', phone);
                        storage.write('is_logged_in', true);
                      } catch (e) {
                        Get.snackbar("Error", controller.error.toString());
                      }
                    },
                  )),
          ],
        ),
      ),
    );
  }
}
