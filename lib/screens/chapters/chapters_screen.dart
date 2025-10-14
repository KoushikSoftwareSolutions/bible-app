import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'chapters_controller.dart';

import '../../services/bible_service.dart';
import '../../theme/theme_controller.dart';

class ChaptersScreen extends StatelessWidget {
  const ChaptersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ChaptersController controller = Get.isRegistered<ChaptersController>()
        ? Get.find<ChaptersController>()
        : Get.put(ChaptersController());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());

    TextStyle titleStyle(TextTheme t, double scale) =>
        (t.titleLarge ?? const TextStyle(fontSize: 20)).copyWith(
          fontFamily: 'Merriweather',
          fontSize: 20 * scale,
          height: 1.05,
        );

    TextStyle metaStyle(TextTheme t, double scale) =>
        (t.bodySmall ?? const TextStyle(fontSize: 12)).copyWith(
          fontStyle: FontStyle.italic,
          fontSize: 14 * scale,
          color: Colors.grey[500],
        );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shadowDark =
        isDark ? Colors.black.withOpacity(0.6) : Colors.black.withOpacity(0.08);
    final shadowLight =
        isDark ? Colors.white.withOpacity(0.06) : Colors.white.withOpacity(0.9);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chapters'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Get.toNamed('/settings'),
          ),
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
                hintText: 'Search chapters...',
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

          final items = controller.filteredChapters;
          if (items.isEmpty) {
            return const Center(child: Text('No chapters available'));
          }

          return Obx(() {
            final scale = themeCtrl.textScale.value;
            final media = MediaQuery.of(context);
            final isLandscape = media.orientation == Orientation.landscape;
            final isWide = media.size.width >= 700;

            Widget buildTile(dynamic item, int index) {
              final id = item is Map && item['id'] != null
                  ? item['id'].toString()
                  : index.toString();
              final title = item is Map && item['reference'] != null
                  ? item['reference'].toString()
                  : 'Chapter ${index + 1}';

              return Card(
                surfaceTintColor: Theme.of(context).colorScheme.surface,
                color: Theme.of(context).colorScheme.surface,
                elevation: 20.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                shadowColor: Colors.black.withOpacity(0.1),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Get.toNamed('/verses/$id'),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        vertical: 16 * (scale > 1 ? scale : 1),
                        horizontal: isLandscape || isWide ? 20 : 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: shadowDark,
                                offset: const Offset(2, 2),
                                blurRadius: 8,
                                spreadRadius: 0,
                              ),
                              BoxShadow(
                                color: shadowLight,
                                offset: const Offset(-2, -2),
                                blurRadius: 8,
                                spreadRadius: 0,
                              ),
                            ],
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.format_list_numbered,
                              color: Theme.of(context).colorScheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: titleStyle(
                                      Theme.of(context).textTheme, scale)),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 14 * scale,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.7),
                                  ),
                                  const SizedBox(width: 8),
                                  _VerseCount(
                                    chapterId: id,
                                    scale: scale,
                                    textStyle: metaStyle(
                                        Theme.of(context).textTheme, scale),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.6)),
                      ],
                    ),
                  ),
                ),
              );
            }

            if (isWide || isLandscape) {
              final cross = media.size.width >= 1000 ? 3 : 2;
              return GridView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cross,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.8,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) => buildTile(items[index], index),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 0),
              itemBuilder: (context, index) => buildTile(items[index], index),
            );
          });
        }),
      ),
    );
  }
}

class _VerseCount extends StatelessWidget {
  final String chapterId;
  final double scale;
  final TextStyle textStyle;

  const _VerseCount({
    required this.chapterId,
    required this.scale,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: Get.find<BibleService>().getVerseCount(chapterId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Text('...', style: textStyle);
        }
        if (snapshot.hasError) {
          return Text('—', style: textStyle);
        }

        final count = snapshot.data ?? 0;
        return Text('$count verses', style: textStyle);
      },
    );
  }
}
