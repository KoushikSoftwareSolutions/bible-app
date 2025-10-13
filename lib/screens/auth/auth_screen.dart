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

    // Controllers not needed after role split; keep minimal state here

    return Scaffold(
      appBar: AppBar(
        title: const Text('Authentication'),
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
      body: LayoutBuilder(builder: (context, c) {
        final isWide = c.maxWidth > 720;
        final hPad = isWide ? 24.0 : 16.0;
        final vPad = isWide ? 20.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Choose account type',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      // ignore: deprecated_member_use
                      Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  child: Icon(Icons.phone,
                      color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('Normal user'),
                subtitle: const Text('Login once with your phone number'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.toNamed('/login/phone'),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  child: Icon(Icons.admin_panel_settings,
                      color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('Admin'),
                subtitle: const Text('Email and password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.to(() => const AdminScreen()),
              ),
            ],
          ),
        );
      }),
    );
  }
}
