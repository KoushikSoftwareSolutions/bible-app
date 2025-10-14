import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'verses_controller.dart';
import '../../utils/meanings_service.dart';
import '../../theme/theme_controller.dart';
import 'package:flutter/gestures.dart';
import '../meanings/meaning_edit_screen.dart';

class VersesScreen extends StatelessWidget {
  const VersesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final VersesController controller = Get.isRegistered<VersesController>()
        ? Get.find<VersesController>()
        : Get.put(VersesController());

    // ensure MeaningsService is available and initialize its storage in background
    final MeaningsService meanings = Get.isRegistered<MeaningsService>()
        ? Get.find<MeaningsService>()
        : Get.put<MeaningsService>(MeaningsService());
    // initialize async load without blocking build
    meanings.init();
    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());
    final title = controller.chapterId ?? 'Verses';

    return Scaffold(
      appBar: AppBar(
        title: Text("$title Chapter"),
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Get.toNamed('/settings'),
          ),
        ],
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
                  ? Colors.black.withOpacity(0.6)
                  : Colors.black.withOpacity(0.08);
              final shadowLight = isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.white.withOpacity(0.9);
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
                          Text(
                            text.split('\n').first,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: accessible ? 28 : null),
                          ),
                          const SizedBox(height: 12),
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
                          Text(
                            text.split('\n').first,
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
                    child: _buildTappableParagraph(
                        context, text, controller, meanings,
                        style: accessible
                            ? Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontSize: 18)
                            : null),
                  );
                }

                // Default: render as normal verse with small reference and body text
                // Use a Row so the verse number sits in a left column and the text wraps nicely
                return Container(
                  decoration: neumoCard(context),
                  padding:
                      EdgeInsets.symmetric(vertical: vPad, horizontal: hPad),
                  margin: EdgeInsets.only(bottom: accessible ? 16.0 : 8.0),
                  child: Row(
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
                          text.substring(2),
                          controller,
                          meanings,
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
                );
              },
            );
          }),
        );
      }),
    );
  }
}

Widget _buildTappableParagraph(BuildContext context, String text,
    VersesController controller, MeaningsService meanings,
    {TextStyle? style, bool collapseNewlines = false}) {
  final verseId = controller.chapterId ?? 'unknown_chapter';

  // Optionally collapse newlines for normal verse layout
  final prepared =
      collapseNewlines ? text.replaceAll(RegExp(r'\s+'), ' ') : text;
  // Split text into tokens (words and whitespace) to preserve spacing
  final tokens =
      RegExp(r'\S+|\s+').allMatches(prepared).map((m) => m.group(0)!).toList();

  final List<TextSpan> tSpans = [];
  for (final token in tokens) {
    // if token is whitespace, render plainly
    if (token.trim().isEmpty) {
      tSpans.add(TextSpan(text: token));
      continue;
    }

    final normalizedWord = token;
    // Build recognizer that navigates to the edit page for this word
    final recognizer = TapGestureRecognizer()
      ..onTap = () async {
        await Get.to<bool?>(
            () => MeaningEditScreen(verseId: verseId, word: normalizedWord));
        // If editing saved something, MeaningsService will increment version and UI will update via Obx
      };

    // Use Obx to reactively style words that already have meanings
    tSpans.add(TextSpan(
        text: token,
        recognizer: recognizer,
        style: style ?? Theme.of(context).textTheme.bodyLarge));
  }

  // Wrap in Obx so that when meanings.version changes the spans rebuild (to show highlights)
  return Obx(() {
    // read reactive to trigger rebuild
    // read reactive version so Obx rebuilds when meanings change
    meanings.version.value;
    final highlightedSpans = tSpans.map((sp) {
      if ((sp.text ?? '').trim().isEmpty) return sp;
      final has = meanings.getEntry(verseId, sp.text ?? '') != null;
      if (has) {
        return TextSpan(
          text: sp.text,
          recognizer: sp.recognizer,
          style: (sp.style ?? Theme.of(context).textTheme.bodyLarge)?.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: Theme.of(context).colorScheme.primary,
            color: Colors.black,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.yellow,
          ),
        );
      }
      return sp;
    }).toList();

    return RichText(
        text: TextSpan(
            children: highlightedSpans,
            style: style ?? Theme.of(context).textTheme.bodyLarge));
  });
}
