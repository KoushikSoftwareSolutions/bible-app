import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'users_controller.dart';
import '../../theme/theme_controller.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import '../../widgets/responsive_wrapper.dart';
import '../../widgets/premium_card.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final UsersController controller = Get.isRegistered<UsersController>()
        ? Get.find<UsersController>()
        : Get.put(UsersController());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        actions: [
          IconButton(
            tooltip: 'Download CSV',
            icon: const Icon(Icons.download),
            onPressed: () async {
              try {
                final items = controller.users;
                if (items.isEmpty) {
                  Get.snackbar('No data', 'There are no users to export');
                  return;
                }

                // Build CSV rows
                final rows = <List<String>>[];
                rows.add(['phone', 'createdAt', 'lastLogin']);
                for (final u in items) {
                  final phone = u['phoneNumber'] ?? u['phone'] ?? '';
                  String created = '';
                  String last = '';
                  if (u['createdAt'] is DateTime) {
                    created = (u['createdAt'] as DateTime).toIso8601String();
                  } else if (u['createdAt'] is int) {
                    created =
                        DateTime.fromMillisecondsSinceEpoch(u['createdAt'])
                            .toIso8601String();
                  }
                  if (u['lastLogin'] is DateTime) {
                    last = (u['lastLogin'] as DateTime).toIso8601String();
                  } else if (u['lastLogin'] is int) {
                    last = DateTime.fromMillisecondsSinceEpoch(u['lastLogin'])
                        .toIso8601String();
                  }
                  rows.add([phone, created, last]);
                }

                final csv = const ListToCsvConverter().convert(rows);

                // Prefer user's Documents folder on Windows for easy access
                Directory exportDir;
                if (Platform.isWindows) {
                  final env = Platform.environment;
                  final userProfile = env['USERPROFILE'];
                  if (userProfile != null && userProfile.isNotEmpty) {
                    final docsPath =
                        '$userProfile${Platform.pathSeparator}Documents';
                    exportDir = Directory(docsPath);
                  } else {
                    exportDir = await getApplicationDocumentsDirectory();
                  }
                } else {
                  exportDir = await getApplicationDocumentsDirectory();
                }

                // Ensure directory exists
                await exportDir.create(recursive: true);

                final file = File(
                    '${exportDir.path}${Platform.pathSeparator}telugu_bible_users_${DateTime.now().millisecondsSinceEpoch}.csv');
                // CSV saved to file.path (logging suppressed)
                await file.writeAsString(csv, flush: true);

                Get.snackbar('Exported', 'Saved CSV to ${file.path}');
              } catch (e) {
                Get.snackbar('Export failed', e.toString());
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: Obx(() {
            if (controller.error.value != null) {
              return Center(child: Text('Error: ${controller.error.value}'));
            }
            if (controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            final items = controller.users;
            if (items.isEmpty) {
              return const Center(child: Text('No users found'));
            }

            final media = MediaQuery.of(context);
            final scale = themeCtrl.textScale.value;
            final isWide = media.size.width > 700;

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final u = items[index];
                final phone = u['phoneNumber'] ?? u['phone'] ?? 'Unknown';
                final created = u['createdAt'] is DateTime
                    ? (u['createdAt'] as DateTime).toLocal()
                    : null;
                final last = u['lastLogin'] is DateTime
                    ? (u['lastLogin'] as DateTime).toLocal()
                    : null;

                return PremiumCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withAlpha((0.12 * 255).round()),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.person,
                            color: Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              phone,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium!
                                  .copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16 * scale,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Created: ${created != null ? created.toString().split('.')[0] : '-'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Last login: ${last != null ? last.toString().split('.')[0] : '-'}',
                              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: (30 * index).ms).slideY(begin: 0.1);
              },
            );
          }),
        ),
      ),
    );
  }
}
