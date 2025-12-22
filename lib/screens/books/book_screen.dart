import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'books_controller.dart';
import '../../services/bible_service.dart';
// import '../../controllers/theme_controller.dart';
import '../../theme/theme_controller.dart';
import '../../services/auth_service.dart';
import 'package:get_storage/get_storage.dart';

class BookScreen extends StatelessWidget {
  const BookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // AuthController not required here; use AuthService directly when needed
    final BooksController controller = Get.isRegistered<BooksController>()
        ? Get.find<BooksController>()
        : Get.put(BooksController());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());

    // Serif style for the large titles. If a custom font is not available,
    // fall back to a common serif (Georgia) to approximate the design.
    TextStyle titleBase(TextTheme textTheme, double scale) {
      final base = textTheme.titleLarge ?? const TextStyle(fontSize: 20);
      return base.copyWith(
        fontFamily: 'Merriweather', // try to match the serif look
        fontSize: 20 * scale,
        height: 1.05,
        fontWeight: FontWeight.w400,
      );
    }

    TextStyle subtitleBase(TextTheme textTheme, double scale) {
      final base = textTheme.bodySmall ?? const TextStyle(fontSize: 14);
      return base.copyWith(
        fontStyle: FontStyle.italic,
        fontSize: 14 * scale,
        color: Theme.of(context)
            .colorScheme
            .onSurface
            .withAlpha((0.6 * 255).round()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Books'),
        centerTitle: true,
        actions: [
          // Settings removed temporarily
          Builder(builder: (context) {
            final box = Get.isRegistered<GetStorage>()
                ? Get.find<GetStorage>()
                : GetStorage();
            final isAdmin = box.read('is_admin') == true;
            final isLogged = box.read('is_logged_in') == true;
            // Build action buttons depending on state
            final List<Widget> actions = [];
            if (isAdmin) {
              actions.add(IconButton(
                tooltip: 'Users',
                icon: const Icon(Icons.group),
                onPressed: () => Get.toNamed('/users'),
              ));
              actions.add(IconButton(
                tooltip: 'Manage Meanings',
                icon: const Icon(Icons.manage_search),
                onPressed: () => Get.toNamed('/meanings/manage'),
              ));
            }
            if (isLogged) {
              actions.add(IconButton(
                tooltip: 'Logout',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  try {
                    final authSvc = Get.isRegistered<AuthService>()
                        ? Get.find<AuthService>()
                        : Get.put(AuthService());

                    if (isAdmin) {
                      await authSvc.signOutAdmin();
                    } else {
                      await authSvc.signOutUser();
                    }

                    // Defensive: clear persistent flags
                    box.write('is_logged_in', false);
                    box.write('is_admin', false);
                    box.remove('phone_number');

                    // Navigate to auth screen
                    Get.offAllNamed('/login/user');

                    Get.snackbar(
                      'Logged out',
                      'You have been logged out',
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  } catch (e) {
                    Get.snackbar('Error', e.toString(),
                        snackPosition: SnackPosition.BOTTOM);
                  }
                },
              ));
            }

            if (actions.isEmpty) return const SizedBox.shrink();
            return Row(mainAxisSize: MainAxisSize.min, children: actions);
          }),
        ],
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (v) => controller.search.value = v,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search books...',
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
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.error.value != null) {
            return Center(child: Text('Error: ${controller.error.value}'));
          }

          final items = controller.filteredBooks;
          if (items.isEmpty) {
            return const Center(child: Text('No books available'));
          }

          return Obx(() {
            final scale = themeCtrl.textScale.value;
            final media = MediaQuery.of(context);
            final isLandscape = media.orientation == Orientation.landscape;
            final hPad = isLandscape ? 28.0 : 20.0;
            final vPad = (scale > 1 ? scale : 1) * (isLandscape ? 18.0 : 16.0);
            // final cardColor =
            //     Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.6);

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
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: shadowDark,
                      offset: const Offset(2, 2),
                      blurRadius: 8,
                      spreadRadius: 0),
                  BoxShadow(
                      color: shadowLight,
                      offset: const Offset(-2, -2),
                      blurRadius: 8,
                      spreadRadius: 0),
                ],
              );
            }

            return Row(
              children: [
                // Left gradient rail

                // Main list area
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final id = item is Map && item['id'] != null
                          ? item['id'].toString()
                          : index.toString();
                      final title = item is Map && item['nameLong'] != null
                          ? item['nameLong'].toString()
                          : 'Book $index';
                      // We'll fetch chapter list for the book via BibleService and count
                      // the returned items. Use FutureBuilder to avoid blocking build.

                      return InkWell(
                        onTap: () => Get.toNamed('/chapters/$id'),
                        child: Container(
                          margin: EdgeInsets.symmetric(
                              vertical: isLandscape ? 10 : 5,
                              horizontal: isLandscape ? 16 : 12),
                          decoration: neumoCard(context),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                vertical: vPad, horizontal: hPad),
                            child: Row(children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withAlpha((0.12 * 255).round()),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.menu_book,
                                    color:
                                        Theme.of(context).colorScheme.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: titleBase(
                                          Theme.of(context).textTheme, scale),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.menu_book,
                                          size: 14 * scale,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              // ignore: deprecated_member_use
                                              .withOpacity(0.7),
                                        ),
                                        const SizedBox(width: 8),
                                        _ChapterCount(
                                          bookId: id,
                                          scale: scale,
                                          textStyle: subtitleBase(
                                              Theme.of(context).textTheme,
                                              scale),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          });
        }),
      ),
    );
  }
}

class _ChapterCount extends StatelessWidget {
  final String bookId;
  final double scale;
  final TextStyle textStyle;

  const _ChapterCount(
      {required this.bookId, required this.scale, required this.textStyle});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: BibleService().fetchAllChapters(bookId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Text('...', style: textStyle);
        }
        if (snapshot.hasError) {
          return Text('—', style: textStyle);
        }

        final data = snapshot.data;
        // The API may return a map with 'data' key, or a direct list. Handle both.
        int count = 0;
        if (data == null) {
          count = 0;
        } else if (data is Map && data['data'] is List) {
          count = (data['data'] as List).length;
        } else if (data is List) {
          count = data.length;
        } else if (data is Map && data['items'] is List) {
          count = (data['items'] as List).length;
        } else {
          // Try to find the first List value in the map
          if (data is Map) {
            for (final v in data.values) {
              if (v is List) {
                count = v.length;
                break;
              }
            }
          }
        }

        final text = count > 0 ? '$count Chapters' : '—';
        return Text(text, style: textStyle);
      },
    );
  }
}
