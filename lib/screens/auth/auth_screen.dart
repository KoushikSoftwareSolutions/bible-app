import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../books/book_screen.dart';
import 'admin_screen.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = GetStorage();

    // If already logged in, skip auth screen entirely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final logged = storage.read('is_logged_in') == true;
      if (logged) {
        Get.offAll(() => const BookScreen());
      }
    });

    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    InputDecoration deco(String hint, BuildContext ctx) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Theme.of(ctx).colorScheme.surfaceVariant.withOpacity(0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Authentication'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
      ),
      body: LayoutBuilder(builder: (context, c) {
        final isWide = c.maxWidth > 720;
        final hPad = isWide ? 24.0 : 16.0;
        final vPad = isWide ? 20.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Continue as Guest',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: deco('Enter phone number', context),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.login),
                label: const Text('Login with Phone'),
                onPressed: () {
                  final phone = phoneCtrl.text.trim();
                  if (phone.isEmpty || phone.length < 8) {
                    Get.snackbar('Invalid', 'Please enter a valid phone number',
                        snackPosition: SnackPosition.BOTTOM);
                    return;
                  }
                  storage.write('user_phone', phone);
                  storage.write('is_logged_in', true);
                  Get.offAll(() => const BookScreen());
                },
              ),
              const SizedBox(height: 24),
              Divider(color: Theme.of(context).dividerColor),
              const SizedBox(height: 24),
              Text('Admin Login',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: deco('Email', context),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: deco('Password', context),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Login as Admin'),
                onPressed: () {
                  // Dummy credentials; replace with Firebase later
                  const adminEmail = 'admin@example.com';
                  const adminPass = 'admin123';
                  if (emailCtrl.text.trim() == adminEmail &&
                      passCtrl.text == adminPass) {
                    storage.write('is_admin', true);
                    storage.write('is_logged_in', true);
                    Get.offAll(() => const BookScreen());
                  } else {
                    Get.snackbar('Denied', 'Invalid admin credentials',
                        snackPosition: SnackPosition.BOTTOM);
                  }
                },
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Get.to(() => const AdminScreen()),
                  child: const Text('Open admin screen'),
                ),
              )
            ],
          ),
        );
      }),
    );
  }
}
