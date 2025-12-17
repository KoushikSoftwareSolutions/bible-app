import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'verses_controller.dart';
import '../../services/word_meanings_service.dart';
import '../../services/auth_service.dart';
import '../../services/verse_comments_service.dart';
import '../../theme/theme_controller.dart';
import 'package:flutter/gestures.dart';

class VersesScreen extends StatelessWidget {
  const VersesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final VersesController controller = Get.isRegistered<VersesController>()
        ? Get.find<VersesController>()
        : Get.put(VersesController());

    // ensure WordMeaningsService is available
    final WordMeaningsService wordMeanings = Get.find<WordMeaningsService>();

    // ensure AuthService is available
    final AuthService authService = Get.find<AuthService>();

    // ensure VerseCommentsService is available
    final VerseCommentsService commentsService =
        Get.isRegistered<VerseCommentsService>()
            ? Get.find<VerseCommentsService>()
            : Get.put(VerseCommentsService());

    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());
    final title = controller.chapterId ?? 'Verses';

    return Scaffold(
      appBar: AppBar(
        title: Text("Chapter ${title.split('.').last}"),
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        centerTitle: true,
        // Settings removed temporarily
        actions: [],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (v) => controller.search.value = v,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search verses...',
                filled: true,
                fillColor: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    // ignore: deprecated_member_use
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
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.error.value != null) {
          return Center(child: Text('Error: ${controller.error.value}'));
        }

        final items = controller.filteredVerses;
        if (items.isEmpty) {
          return const Center(child: Text('No verses available'));
        }

        // Deduplicate by normalized text to avoid showing repeated paragraphs/verses
        final seen = <String>{};
        final uniqueItems = <dynamic>[]; // keep original item type (Verse)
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

        return RefreshIndicator(
          onRefresh: controller.refreshVerses,
          child: Obx(() {
            final accessible = themeCtrl.textScale.value > 1.1;
            final media = MediaQuery.of(context);
            final isLandscape = media.orientation == Orientation.landscape;
            BoxDecoration neumoCard(BuildContext ctx) {
              final scheme = Theme.of(ctx).colorScheme;
              final isDark = Theme.of(ctx).brightness == Brightness.dark;
              final base = scheme.surface;
              final shadowDark = isDark
                  // ignore: deprecated_member_use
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

            final hPad = isLandscape ? 24.0 : 16.0;
            final vPad = isLandscape
                ? (accessible ? 16.0 : 12.0)
                : (accessible ? 18.0 : 12.0);
            return ListView.separated(
              padding: EdgeInsets.symmetric(
                  vertical: accessible ? 18 : 12,
                  horizontal: accessible ? 20 : 16),
              itemCount: uniqueItems.length,
              separatorBuilder: (_, __) =>
                  SizedBox(height: accessible ? 18 : 12),
              itemBuilder: (context, index) {
                final item = uniqueItems[index];
                final ref = item.reference;
                final text = item.text;

                // If ref is a style code like 'mt','is','ip','io1' treat as intro paragraph
                if (ref == 'mt' ||
                    ref == 'is' ||
                    ref.startsWith('io') ||
                    ref == 'ip') {
                  // Map style to typography
                  if (ref == 'mt') {
                    // Main title
                    return Container(
                      decoration: neumoCard(context),
                      padding: EdgeInsets.symmetric(
                          vertical: vPad, horizontal: hPad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 8),
                          _buildTappableParagraph(
                            context,
                            text.split('\n').first,
                            controller,
                            wordMeanings,
                            authService,
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: accessible ? 28 : null),
                          ),
                          const SizedBox(height: 12),
                          _buildCommentSection(
                            context,
                            item,
                            controller,
                            commentsService,
                            authService,
                            accessible,
                          ),
                        ],
                      ),
                    );
                  }

                  if (ref == 'is') {
                    return Container(
                      // decoration: neumoCard(context),
                      padding: EdgeInsets.symmetric(
                          vertical: vPad, horizontal: hPad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTappableParagraph(
                            context,
                            text.split('\n').first,
                            controller,
                            wordMeanings,
                            authService,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.fontSize ??
                                      20,
                                ),
                          ),
                          _buildCommentSection(
                            context,
                            item,
                            controller,
                            commentsService,
                            authService,
                            accessible,
                          ),
                          // const SizedBox(height: 8),
                          // Text(
                          //   text,
                          //   style: Theme.of(context).textTheme.bodyLarge,
                          // ),
                        ],
                      ),
                    );
                  }

                  // ip and io* are paragraph-like
                  return Container(
                    decoration: neumoCard(context),
                    padding:
                        EdgeInsets.symmetric(vertical: vPad, horizontal: hPad),
                    margin: EdgeInsets.only(bottom: accessible ? 18.0 : 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTappableParagraph(context, text, controller,
                            wordMeanings, authService,
                            style: accessible
                                ? Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(fontSize: 18)
                                : null),
                        _buildCommentSection(
                          context,
                          item,
                          controller,
                          commentsService,
                          authService,
                          accessible,
                        ),
                      ],
                    ),
                  );
                }

                // Default: render as normal verse with small reference and body text
                // Use a Row so the verse number sits in a left column and the text wraps nicely
                return Container(
                  decoration: neumoCard(context),
                  padding:
                      EdgeInsets.symmetric(vertical: vPad, horizontal: hPad),
                  margin: EdgeInsets.only(bottom: accessible ? 16.0 : 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // fixed-width column for verse number
                          SizedBox(
                            width: accessible ? 56 : 40,
                            child: ref.isNotEmpty
                                ? Text(
                                    ref,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            fontSize: accessible ? 16 : 18),
                                    textAlign: TextAlign.left,
                                  )
                                : const SizedBox.shrink(),
                          ),
                          SizedBox(width: accessible ? 12 : 8),
                          // flexible text column
                          Expanded(
                            child: _buildTappableParagraph(
                              context,
                              text.trim().replaceFirst(RegExp(r'^\d+\s+'), ''),
                              controller,
                              wordMeanings,
                              authService,
                              style: accessible
                                  ? Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontSize: 18)
                                  : Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontSize: 18),
                              collapseNewlines: true,
                            ),
                          ),
                        ],
                      ),
                      // Add comment section below verse
                      _buildCommentSection(
                        context,
                        item,
                        controller,
                        commentsService,
                        authService,
                        accessible,
                      ),
                    ],
                  ),
                );
              },
            );
          }),
        );
      }),
    );
  }
}

Widget _buildTappableParagraph(
    BuildContext context,
    String text,
    VersesController controller,
    WordMeaningsService wordMeanings,
    AuthService authService,
    {TextStyle? style,
    bool collapseNewlines = false}) {
  // Optionally collapse newlines for normal verse layout
  final prepared =
      collapseNewlines ? text.replaceAll(RegExp(r'\s+'), ' ') : text;
  // Split text into tokens (words and whitespace) to preserve spacing
  final tokens =
      RegExp(r'\S+|\s+').allMatches(prepared).map((m) => m.group(0)!).toList();

  // Extract words for batch checking
  final words = tokens.where((token) => token.trim().isNotEmpty).toList();

  // Preload meanings for all words in this paragraph
  wordMeanings.preloadMeanings(words);

  // Wrap in Obx so that when wordMeanings.version changes the spans rebuild
  return Obx(() {
    // read reactive version so Obx rebuilds when meanings change
    wordMeanings.version.value;

    final List<TextSpan> tSpans = [];

    for (final token in tokens) {
      // if token is whitespace, render plainly
      if (token.trim().isEmpty) {
        tSpans.add(TextSpan(text: token));
        continue;
      }

      final word = token.trim();
      final hasMeaning = wordMeanings.hasMeaningInCache(word);
      final isAdmin = authService.isAdmin.value;

      // Make words tappable based on user role and meaning availability
      TapGestureRecognizer? recognizer;
      if (isAdmin || hasMeaning) {
        recognizer = TapGestureRecognizer()
          ..onTap = () async {
            if (isAdmin) {
              // Admin users can tap any word to edit/add meaning
              await Get.toNamed('/meanings/edit', arguments: {'word': word});
            } else {
              // Normal users can only tap words with meanings to view
              await Get.toNamed('/meanings/view', arguments: {'word': word});
            }
          };
      }

      // Style words based on whether they have meanings and user role
      TextStyle wordStyle;
      if (hasMeaning) {
        // Highlight words that have meanings (for all users)
        wordStyle = (style ?? Theme.of(context).textTheme.bodyLarge)?.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: Theme.of(context).colorScheme.primary,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withAlpha((0.3 * 255).round()),
            ) ??
            const TextStyle();
      } else if (isAdmin) {
        // For admin users, show subtle indication that words are tappable
        wordStyle = (style ?? Theme.of(context).textTheme.bodyLarge)?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withAlpha((0.8 * 255).round()),
              fontWeight: FontWeight.w500,
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withAlpha((0.3 * 255).round()),
            ) ??
            const TextStyle();
      } else {
        // Regular style for words without meanings (normal users)
        wordStyle =
            style ?? Theme.of(context).textTheme.bodyLarge ?? const TextStyle();
      }

      tSpans.add(TextSpan(
        text: token,
        recognizer: recognizer,
        style: wordStyle,
      ));
    }

    return RichText(
      text: TextSpan(
        children: tSpans,
        style: style ?? Theme.of(context).textTheme.bodyLarge,
      ),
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

  // Show comment section for verses and intro chapters that have a valid key
  if (verseKey == null) return const SizedBox.shrink();

  return Obx(() {
    // React to changes in comments
    commentsService.version.value;

    final comment = commentsService.getCachedComment(verseKey);
    final hasComment = comment != null && comment.isNotEmpty;
    final isAdmin = authService.isAdmin.value;

    // Don't show anything if no comment and not admin
    if (!hasComment && !isAdmin) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasComment || isAdmin) const SizedBox(height: 12),

        // Show comment if exists
        if (hasComment)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .secondaryContainer
                  .withAlpha((0.5 * 255).round()),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outline
                    .withAlpha((0.3 * 255).round()),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.note_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    comment,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: accessible ? 15 : 14,
                          fontStyle: FontStyle.italic,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                        ),
                  ),
                ),
                if (isAdmin) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _showCommentDialog(
                      context,
                      verseKey,
                      commentsService,
                      verse.reference,
                      initialComment: comment,
                    ),
                    child: Icon(
                      Icons.edit,
                      size: 16,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),

        // Show add button for admin if no comment
        if (!hasComment && isAdmin)
          TextButton.icon(
            onPressed: () => _showCommentDialog(
              context,
              verseKey,
              commentsService,
              verse.reference,
            ),
            icon: const Icon(Icons.add_comment, size: 16),
            label: Text(
              'Add comment',
              style: TextStyle(fontSize: accessible ? 14 : 13),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          ),
      ],
    );
  });
}

void _showCommentDialog(BuildContext context, String verseKey,
    VerseCommentsService commentsService, String verseReference,
    {String? initialComment}) {
  final controller = TextEditingController(text: initialComment ?? '');

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Comment for Verse $verseReference'),
      content: TextField(
        controller: controller,
        maxLines: 5,
        decoration: const InputDecoration(
          hintText: 'Enter your comment here...',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        if (initialComment != null)
          TextButton(
            onPressed: () async {
              // Delete comment
              final success = await commentsService.saveComment(verseKey, '');
              if (context.mounted) {
                Navigator.of(context).pop();
                if (success) {
                  Get.snackbar(
                    'Success',
                    'Comment deleted',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                } else {
                  Get.snackbar(
                    'Error',
                    'Failed to delete comment',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              }
            },
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final comment = controller.text.trim();
            final success =
                await commentsService.saveComment(verseKey, comment);

            if (context.mounted) {
              Navigator.of(context).pop();
              if (success) {
                Get.snackbar(
                  'Success',
                  comment.isEmpty ? 'Comment deleted' : 'Comment saved',
                  snackPosition: SnackPosition.BOTTOM,
                );
              } else {
                Get.snackbar(
                  'Error',
                  'Failed to save comment',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
