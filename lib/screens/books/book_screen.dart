import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math' as math;
import 'books_controller.dart';
import '../../services/bible_service.dart';
import '../../theme/theme_controller.dart';
import '../../services/auth_service.dart';
import 'package:get_storage/get_storage.dart';
import '../../widgets/responsive_wrapper.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/search_highlight_text.dart';
import '../../widgets/global_search_results_list.dart';
import 'package:google_fonts/google_fonts.dart';

class BookScreen extends StatefulWidget {
  const BookScreen({super.key});

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  final PageController _pageCtrl = PageController(viewportFraction: 0.7);
  double _currentPage = 0.0;

  @override
  void initState() {
    super.initState();
    _pageCtrl.addListener(() {
      setState(() {
        _currentPage = _pageCtrl.page ?? 0.0;
      });
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BooksController controller = Get.isRegistered<BooksController>()
        ? Get.find<BooksController>()
        : Get.put(BooksController());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());
    
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Library',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [_buildActions(context)],
      ),
      body: AuroraBackground(
        isDark: isDark,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 60),
            // Floating Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: GlassContainer(
                    blur: 20,
                    opacity: 0.2,
                    borderRadius: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                        hintText: 'Search for a book...',
                        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
                            ),
                        prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.2),

            const SizedBox(height: 20),

            // Book Carousel / Grid
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.error.value != null) {
                  return Center(child: Text('Error: ${controller.error.value}'));
                }

                final items = controller.filteredBooks;
                if (items.isEmpty) {
                  return GlobalSearchResultsList(query: controller.search.value);
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    // Mobile: 3D Carousel
                    if (constraints.maxWidth < 600) {
                      return PageView.builder(
                        controller: _pageCtrl,
                        itemCount: items.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          // 3D Interpolation
                          final delta = index - _currentPage;
                          final scale = (1 - (delta.abs() * 0.2)).clamp(0.8, 1.0);
                          final opacity = (1 - (delta.abs() * 0.5)).clamp(0.5, 1.0);
                          final rotation = delta * math.pi / 20;

                          final item = items[index];
                          final id = item is Map && item['id'] != null
                              ? item['id'].toString()
                              : index.toString();
                          final title = item is Map && item['nameLong'] != null
                              ? item['nameLong'].toString()
                              : 'Book $index';

                          return Transform(
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.002) // Perspective
                              ..rotateY(rotation)
                              ..scale(scale),
                            alignment: Alignment.center,
                            child: Opacity(
                              opacity: opacity,
                              child: GestureDetector(
                                onTap: () => Get.toNamed('/chapters/$id', arguments: {'bookName': title}),
                                child: _buildBookCover(context, title, id, index, controller),
                              ),
                            ),
                          );
                        },
                      );
                    } 
                    // Tablet/Desktop: Grid View
                    else {
                      return GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth > 900 ? 4 : 3,
                          childAspectRatio: 0.8,
                          crossAxisSpacing: 30,
                          mainAxisSpacing: 30,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                           final item = items[index];
                           final id = item is Map && item['id'] != null
                              ? item['id'].toString()
                              : index.toString();
                           final title = item is Map && item['nameLong'] != null
                              ? item['nameLong'].toString()
                              : 'Book $index';
                              
                           return GestureDetector(
                              onTap: () => Get.toNamed('/chapters/$id', arguments: {'bookName': title}),
                              child: _buildBookCover(context, title, id, index, controller),
                           ).animate().fadeIn(delay: (30 * index).ms).slideY(begin: 0.2);
                        },
                      );
                    }
                  },
                );
              }),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildBookCover(BuildContext context, String title, String id, int index, BooksController controller) {
      // Procedural cover generation
      final gradients = [
        [const Color(0xFF4facfe), const Color(0xFF00f2fe)], // Blue
        [const Color(0xFF43e97b), const Color(0xFF38f9d7)], // Green
        [const Color(0xFFfa709a), const Color(0xFFfee140)], // Pink/Yellow
        [const Color(0xFF667eea), const Color(0xFF764ba2)], // Purple
        [const Color(0xFFff9a9e), const Color(0xFFfecfef)], // Peach
      ];
      final gradient = gradients[index % gradients.length];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
      child: GlassContainer(
        opacity: 0.1,
        blur: 10,
        borderRadius: 24,
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [
                 gradient[0].withOpacity(0.9), 
                 gradient[1].withOpacity(0.8)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient[0].withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ]
          ),
          child: Stack(
            children: [
              // Artistic Circle
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           Text(
                            title.substring(0, 1),
                            style: GoogleFonts.outfit(
                              fontSize: 60,
                              fontWeight: FontWeight.w900,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                          Container(height: 2, width: 40, color: Colors.white.withOpacity(0.5)),
                        ],
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SearchHighlightText(
                          title,
                          query: controller.search.value,
                          style: GoogleFonts.lora(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                            'Book',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Builder(builder: (context) {
      final box = Get.isRegistered<GetStorage>()
          ? Get.find<GetStorage>()
          : GetStorage();
      final isAdmin = box.read('is_admin') == true;
      final isLogged = box.read('is_logged_in') == true;

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isAdmin) ...[
            IconButton(
              tooltip: 'Users',
              icon: const Icon(Icons.group_outlined),
              onPressed: () => Get.toNamed('/users'),
            ),
            IconButton(
              tooltip: 'Manage Meanings',
              icon: const Icon(Icons.library_books_outlined),
              onPressed: () => Get.toNamed('/meanings/manage'),
            ),
          ],
          if (isLogged)
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final authSvc = Get.isRegistered<AuthService>()
                    ? Get.find<AuthService>()
                    : Get.put(AuthService());
                if (isAdmin) {
                  await authSvc.signOutAdmin();
                } else {
                  await authSvc.signOutUser();
                }
                box.write('is_logged_in', false);
                box.write('is_admin', false);
                box.remove('phone_number');
                Get.offAllNamed('/login/user');
                Get.snackbar('Logged out', 'See you soon!',
                    snackPosition: SnackPosition.BOTTOM);
              },
            ),
        ],
      );
    });
  }
}



class _ChapterCount extends StatelessWidget {
  final String bookId;
  final TextStyle textStyle;

  const _ChapterCount({required this.bookId, required this.textStyle});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: BibleService().fetchAllChapters(bookId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: textStyle.color,
            ),
          );
        }
        if (snapshot.hasError) return Text('—', style: textStyle);

        final data = snapshot.data;
        int count = 0;
        try {
          if (data == null) {
            count = 0;
          } else if (data is Map && data['data'] is List) {
            count = (data['data'] as List).length;
          } else if (data is List) {
            count = data.length;
          } else if (data is Map && data['items'] is List) {
            count = (data['items'] as List).length;
          } else if (data is Map) {
            for (final v in data.values) {
              if (v is List) {
                count = v.length;
                break;
              }
            }
          }
        } catch (_) {}

        return Text(count > 0 ? '$count Chapters' : '—', style: textStyle);
      },
    );
  }
}
