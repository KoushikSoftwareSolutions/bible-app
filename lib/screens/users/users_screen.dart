import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'users_controller.dart';
import '../../theme/theme_controller.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:csv/csv.dart';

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

    TextStyle titleBase(TextTheme tt, double scale) {
      final base = tt.titleMedium ?? const TextStyle(fontSize: 16);
      return base.copyWith(fontWeight: FontWeight.w600, fontSize: 16 * scale);
    }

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
      body: Obx(() {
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
        final isLandscape = media.orientation == Orientation.landscape;
        final scale = themeCtrl.textScale.value;
        final hPad = isLandscape ? 24.0 : 16.0;
        final vPad = isLandscape ? 16.0 : 12.0;

        BoxDecoration neumoCard(BuildContext ctx) {
          final scheme = Theme.of(ctx).colorScheme;
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final base = scheme.surface;
          final shadowDark = isDark
              ? Colors.black.withAlpha((0.6 * 255).round())
              : Colors.black.withAlpha((0.08 * 255).round());
          final shadowLight = isDark
              ? Colors.white.withAlpha((0.06 * 255).round())
              : Colors.white.withAlpha((0.9 * 255).round());
          return BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: shadowDark, offset: const Offset(2, 2), blurRadius: 8),
              BoxShadow(
                  color: shadowLight,
                  offset: const Offset(-2, -2),
                  blurRadius: 8),
            ],
          );
        }

        return ListView.separated(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          separatorBuilder: (_, __) => SizedBox(height: vPad),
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

            return Container(
              decoration: neumoCard(context),
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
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
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.person,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(phone,
                            style:
                                titleBase(Theme.of(context).textTheme, scale)),
                        const SizedBox(height: 6),
                        Text(
                          'Created: ${created != null ? created.toString() : '-'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last login: ${last != null ? last.toString() : '-'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
