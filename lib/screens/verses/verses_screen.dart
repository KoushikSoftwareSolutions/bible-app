import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'verses_controller.dart';
import '../../services/word_meanings_service.dart';
import '../../services/auth_service.dart';
import '../../services/verse_comments_service.dart';
import '../../theme/theme_controller.dart';
import 'package:flutter/gestures.dart';

import '../../widgets/glass_container.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/global_search_results_list.dart';

class VersesScreen extends StatefulWidget {
  const VersesScreen({super.key});

  @override
  State<VersesScreen> createState() => _VersesScreenState();
}

class _VersesScreenState extends State<VersesScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  final RxBool _showControls = true.obs;
  final RxBool _showSearch = false.obs; // New search visibility state
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Hide controls on scroll down, show on scroll up
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.userScrollDirection.index == 1) { // Reverse/Up
        if (!_showControls.value) _showControls.value = true;
      } else if (_scrollCtrl.position.userScrollDirection.index == 2) { // Forward/Down
        if (_showControls.value) _showControls.value = false;
        // Also hide search on scroll down if desired, but let's keep it if active for now
        // _showSearch.value = false; 
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VersesController controller = Get.isRegistered<VersesController>()
        ? Get.find<VersesController>()
        : Get.put(VersesController());

    final WordMeaningsService wordMeanings = Get.find<WordMeaningsService>();
    final AuthService authService = Get.find<AuthService>();
    final VerseCommentsService commentsService =
        Get.isRegistered<VerseCommentsService>()
            ? Get.find<VerseCommentsService>()
            : Get.put(VerseCommentsService());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());
        
    final chapterId = controller.chapterId ?? 'Verses';
    final parts = chapterId.split('.');
    final chapterNum = parts.isNotEmpty ? parts.last : '1';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text("Chapter $chapterNum", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
        leading: const BackButton(),
      ),
      body: AuroraBackground(
        isDark: isDark,
        child: Stack(
          children: [
            Column(
              children: [
                 SizedBox(height: MediaQuery.of(context).padding.top + 60),

                 // Toggle-able Search Bar
                 Obx(() => AnimatedContainer(
                   duration: 300.ms,
                   height: _showSearch.value ? 70 : 0,
                   curve: Curves.easeInOut,
                   child: SingleChildScrollView(
                     physics: const NeverScrollableScrollPhysics(),
                     child: Center(
                       child: ConstrainedBox(
                         constraints: const BoxConstraints(maxWidth: 800),
                         child: Padding(
                           padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                           child: GlassContainer(
                             blur: 20,
                             opacity: 0.2,
                             borderRadius: 30,
                             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                             child: TextField(
                               focusNode: _searchFocus,
                               onChanged: (v) => controller.search.value = v,
                               onSubmitted: (v) {
                                 if (v.trim().isNotEmpty) {
                                   Get.toNamed('/search', arguments: {'query': v});
                                 }
                               },
                               textInputAction: TextInputAction.search,
                               style: Theme.of(context).textTheme.bodyLarge,
                               decoration: InputDecoration(
                                 hintText: 'Search in this chapter...',
                                 hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                   color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
                                 ),
                                 prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
                                 suffixIcon: IconButton(
                                   icon: const Icon(Icons.close),
                                   onPressed: () {
                                     controller.search.value = '';
                                     _showSearch.value = false;
                                     FocusManager.instance.primaryFocus?.unfocus();
                                   },
                                 ),
                                 border: InputBorder.none,
                                 enabledBorder: InputBorder.none,
                                 focusedBorder: InputBorder.none,
                                 contentPadding: const EdgeInsets.symmetric(vertical: 14),
                               ),
                             ),
                           ),
                         ),
                       ),
                     ),
                   ),
                 )),

                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }
                
                    if (controller.error.value != null) {
                      return Center(child: Text('Error: ${controller.error.value}'));
                    }
                
                    final items = controller.filteredVerses;
                    if (items.isEmpty) {
                  return GlobalSearchResultsList(query: controller.search.value);
              }      
                
                    // Deduplicate logic
                    final seen = <String>{};
                    final uniqueItems = <dynamic>[];
                    String normalize(String s) {
                      var t = s.trim();
                      t = t.replaceAll(RegExp(r'\s+'), ' ');
                      t = t.replaceAll(RegExp(r'[.,;:\-—()"\[\]]'), '');
                      return t.toLowerCase();
                    }
                
                    for (final item in items) {
                      final txt = item.text.toString();
                      final norm = normalize(txt);
                      if (!seen.contains(norm)) {
                        seen.add(norm);
                        uniqueItems.add(item);
                      }
                    }
                
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 800),
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), // Adjusted top padding
                          itemCount: uniqueItems.length,
                          itemBuilder: (context, index) {
                            final item = uniqueItems[index];
                            final ref = item.reference;
                            final text = item.text;
                            final accessible = themeCtrl.textScale.value > 1.1;
                            
                            Widget content;
                    
                            if (ref == 'mt') {
                               // Main Title
                               content = Padding(
                                 padding: const EdgeInsets.only(bottom: 30, top: 20),
                                 child: Center(
                                   child: _buildTappableParagraph(
                                        context,
                                        text.split('\n').first,
                                        controller,
                                        wordMeanings,
                                        authService,
                                        style: GoogleFonts.lora(
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).primaryColor,
                                          height: 1.2
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                 ),
                               );
                            } else if (ref == 'is') {
                               // Section Title
                               content = Padding(
                                 padding: const EdgeInsets.only(top: 24, bottom: 12),
                                 child: _buildTappableParagraph(
                                      context,
                                      text.split('\n').first,
                                      controller,
                                      wordMeanings,
                                      authService,
                                      style: GoogleFonts.outfit(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.secondary,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                               );
                            } else {
                               // Verse
                               final isVerse = (ref != 'mt' && ref != 'is' && !ref.startsWith('io'));
                               
                               content = Container(
                                 margin: const EdgeInsets.only(bottom: 16),
                                 child: Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     Row(
                                       crossAxisAlignment: CrossAxisAlignment.start,
                                       children: [
                                         if (isVerse)
                                           Padding(
                                             padding: const EdgeInsets.only(top: 6, right: 12),
                                             child: Text(
                                               ref,
                                               style: GoogleFonts.outfit(
                                                 fontSize: 12,
                                                 fontWeight: FontWeight.bold,
                                                 color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                                               ),
                                             ),
                                           ),
                                         Expanded(
                                           child: _buildTappableParagraph(
                                             context,
                                             text.trim().replaceFirst(RegExp(r'^\d+\s+'), ''),
                                             controller,
                                             wordMeanings,
                                             authService,
                                             style: GoogleFonts.lora(
                                               fontSize: accessible ? 20 : 18,
                                               height: 1.8, 
                                               color: Theme.of(context).colorScheme.onSurface.withOpacity(0.9),
                                             ),
                                             collapseNewlines: true,
                                           ),
                                         ),
                                       ],
                                     ),
                                     _buildCommentSection(context, item, controller, commentsService, authService, accessible),
                                   ],
                                 ),
                               );
                            }
                    
                            return content.animate().fadeIn(duration: 600.ms, delay: (50 * (index % 5)).ms);
                          },
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),

            // Floating Controls
            Positioned(
              bottom: 30,
              left: 0, 
              right: 0,
              child: Obx(() => AnimatedSlide(
                offset: _showControls.value ? Offset.zero : const Offset(0, 2),
                duration: 300.ms,
                curve: Curves.easeInOut,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400), 
                    child: GlassContainer(
                      blur: 20,
                      opacity: 0.2,
                      borderRadius: 50,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                            onPressed: () {
                              themeCtrl.toggleTheme();
                            },
                          ),
                          Container(width: 1, height: 20, color: Colors.grey.withOpacity(0.5)),
                          IconButton(
                             icon: const Icon(Icons.search),
                             onPressed: () {
                               // Toggle Search Visibility
                               _showSearch.value = !_showSearch.value;
                               if (_showSearch.value) {
                                 _searchFocus.requestFocus();
                               } else {
                                 controller.search.value = ''; // clear search when hiding
                                 FocusManager.instance.primaryFocus?.unfocus();
                               }
                             },
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

// Helpers...

Widget _buildTappableParagraph(
    BuildContext context,
    String text,
    VersesController controller,
    WordMeaningsService wordMeanings,
    AuthService authService,
    {TextStyle? style,
    TextAlign? textAlign,
    bool collapseNewlines = false}) {
      
  final prepared = collapseNewlines ? text.replaceAll(RegExp(r'\s+'), ' ') : text;
  final tokens = RegExp(r'\S+|\s+').allMatches(prepared).map((m) => m.group(0)!).toList();
  final words = tokens.where((token) => token.trim().isNotEmpty).toList();
  wordMeanings.preloadMeanings(words);

  return Obx(() {
    wordMeanings.version.value;
    // Use controller.search.value to get current query
    final query = controller.search.value.trim().toLowerCase();
    final List<TextSpan> tSpans = [];

    for (final token in tokens) {
      if (token.trim().isEmpty) {
        tSpans.add(TextSpan(text: token));
        continue;
      }

      final word = token.trim();
      final lowerWord = word.toLowerCase();
      final hasMeaning = wordMeanings.hasMeaningInCache(word);
      final isAdmin = authService.isAdmin.value;
      final isMatch = query.isNotEmpty && lowerWord.contains(query);

      TapGestureRecognizer? recognizer;
      if (isAdmin || hasMeaning) {
        recognizer = TapGestureRecognizer()
          ..onTap = () async {
            if (isAdmin) {
              await Get.toNamed('/meanings/edit', arguments: {'word': word});
            } else {
              await Get.toNamed('/meanings/view', arguments: {'word': word});
            }
          };
      }

      TextStyle wordStyle = style ?? const TextStyle();
      
      // Meaning style (Base)
      if (hasMeaning) {
        wordStyle = wordStyle.copyWith(
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
          decorationColor: Theme.of(context).colorScheme.primary.withOpacity(0.5),
          decorationThickness: 2,
        );
      }

      // Search Highlight Override
      if (isMatch) {
        wordStyle = wordStyle.copyWith(
          backgroundColor: Colors.yellow.withOpacity(0.4),
          color: Colors.black87, // High contrast for highlight
          fontWeight: FontWeight.bold,
        );
      }

      tSpans.add(TextSpan(text: token, recognizer: recognizer, style: wordStyle));
    }

    return RichText(
      textAlign: textAlign ?? TextAlign.start,
      text: TextSpan(children: tSpans, style: style),
    );
  });
}


Widget _buildCommentSection(
  BuildContext context,
  dynamic verse,
  VersesController controller,
  VerseCommentsService commentsService,
  AuthService authService,
  bool accessible,
) {
  final verseKey = controller.getVerseKey(verse);
  if (verseKey == null) return const SizedBox.shrink();

  return Obx(() {
    commentsService.version.value;
    final comment = commentsService.getCachedComment(verseKey);
    final hasComment = comment != null && comment.isNotEmpty;
    final isAdmin = authService.isAdmin.value;

    if (!hasComment && !isAdmin) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: Theme.of(context).colorScheme.secondary, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            if (hasComment)
              Text(comment, style: GoogleFonts.outfit(
                fontStyle: FontStyle.italic,
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)
              )),
             if (isAdmin)
               Padding(
                 padding: const EdgeInsets.only(top: 4),
                 child: InkWell(
                   onTap: () => _showCommentDialog(context, verseKey, commentsService, verse.reference, initialComment: comment),
                   child: Text(hasComment ? 'Edit Note' : 'Add Note', style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 12)),
                 ),
               )
        ],
      ),
    );
  });
}

void _showCommentDialog(BuildContext context, String verseKey,
    VerseCommentsService commentsService, String verseReference,
    {String? initialComment}) {
   final controller = TextEditingController(text: initialComment ?? '');
   Get.dialog(
     Dialog(
       backgroundColor: Colors.transparent,
       child: GlassContainer(
         blur: 20,
         opacity: 0.9, 
         borderRadius: 24,
         padding: const EdgeInsets.all(24),
         child: Column(
           mainAxisSize: MainAxisSize.min,
           children: [
             Text('Note for $verseReference', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
             const SizedBox(height: 16),
             TextField(
               controller: controller,
               maxLines: 4,
               decoration: InputDecoration(
                 hintText: 'Write your reflection...',
                 filled: true,
                 fillColor: Theme.of(context).colorScheme.surface.withOpacity(0.5),
                 border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
               ),
             ),
             const SizedBox(height: 16),
             Row(
               mainAxisAlignment: MainAxisAlignment.end,
               children: [
                 TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
                 const SizedBox(width: 8),
                 FilledButton(
                   onPressed: () async {
                      await commentsService.saveComment(verseKey, controller.text.trim());
                      if (context.mounted) Navigator.of(context).pop();
                   },
                   child: const Text('Save'),
                 ),
               ],
             )
           ],
         ),
       ),
     )
   );
}
