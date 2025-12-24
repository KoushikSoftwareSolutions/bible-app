import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'chapters_controller.dart';
import '../../services/bible_service.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/responsive_wrapper.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/search_highlight_text.dart';
import '../../widgets/global_search_results_list.dart';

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

    final String bookNameArg = Get.arguments != null && Get.arguments['bookName'] != null
        ? Get.arguments['bookName']
        : 'Chapters';
        
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(bookNameArg, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        leading: const BackButton(),
      ),
      body: AuroraBackground(
        isDark: isDark,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 60),
            
            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: GlassContainer(
                    blur: 15,
                    opacity: 0.15,
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    child: TextField(
                      onChanged: (v) => controller.search.value = v,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) {
                          Get.toNamed('/search', arguments: {'query': v});
                        }
                      },
                      textInputAction: TextInputAction.search,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: 'Search chapters...',
                         hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
                            ),
                        prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.secondary),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
            ).animate().fadeIn().slideY(begin: -0.1),

            const SizedBox(height: 20),

            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.error.value != null) {
                  return Center(child: Text('Error: ${controller.error.value}'));
                }

                final items = controller.filteredChapters;
                if (items.isEmpty) {
                   return GlobalSearchResultsList(query: controller.search.value);
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 150,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final id = item is Map && item['id'] != null
                        ? item['id'].toString()
                        : index.toString();
                    final title = item is Map && item['reference'] != null
                        ? item['reference'].toString()
                        : '${index + 1}';
                    
                    // Extract just the number if possible for the big display
                    // Assuming format like "Genesis 1" -> "1"
                    String displayNum = title;
                    if (title.contains(' ')) {
                        displayNum = title.split(' ').last;
                    }

                    return GestureDetector(
                      onTap: () => Get.toNamed('/verses/$id'),
                      child: GlassContainer(
                        blur: 20,
                        opacity: 0.2, 
                        borderRadius: 30, // Soft shapes
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Theme.of(context).colorScheme.primary.withOpacity(0.8),
                                    Theme.of(context).colorScheme.secondary.withOpacity(0.8),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  )
                                ]
                              ),
                              child: Center(
                                child: SearchHighlightText(
                                  displayNum,
                                  query: controller.search.value,
                                  style: GoogleFonts.outfit(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "Chapter",
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // _VerseCount removed for performance
                          ],
                        ),
                      ).animate().scale(delay: (30 * index).ms, duration: 400.ms, curve: Curves.easeOutBack),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseCount extends StatelessWidget {
  final String chapterId;
  final TextStyle textStyle;

  const _VerseCount({
    required this.chapterId,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: Get.find<BibleService>().getVerseCount(chapterId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
           return SizedBox(width: 6, height: 6, child: CircularProgressIndicator(strokeWidth: 1, color: textStyle.color));
        }
        final count = snapshot.data ?? 0;
        return Text('$count verses', style: textStyle);
      },
    );
  }
}
