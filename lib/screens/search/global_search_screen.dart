import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'global_search_controller.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/search_highlight_text.dart';

class GlobalSearchScreen extends StatelessWidget {
  const GlobalSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(GlobalSearchController());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check if initial query was passed
    final initialQuery = Get.arguments?['query'] as String?;
    if (initialQuery != null && initialQuery.isNotEmpty) {
      controller.query.value = initialQuery;
      // Manually trigger since debounce might miss immediate set
      // Actually debounce listens to stream, so it should fire. 
      // But let's verify if we need to force it.
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text("Universal Search", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Get.back(),
        ),
      ),
      body: AuroraBackground(
        isDark: isDark,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 60),

            // Search Input
            Padding(
               padding: const EdgeInsets.symmetric(horizontal: 24.0),
               child: Center(
                 child: ConstrainedBox(
                   constraints: const BoxConstraints(maxWidth: 800), 
                   child: GlassContainer(
                     blur: 20,
                     opacity: 0.2,
                     borderRadius: 30,
                     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                     child: TextFormField(
                       initialValue: initialQuery,
                       onChanged: (v) => controller.query.value = v,
                       autofocus: initialQuery == null,
                       style: Theme.of(context).textTheme.bodyLarge,
                       decoration: InputDecoration(
                         hintText: 'Search the entire Bible...',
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
            ).animate().fadeIn().slideY(begin: -0.2),

            const SizedBox(height: 20),

            // Results
            Expanded(
              child: Obx(() {
                 if (controller.isLoading.value) {
                   return const Center(child: CircularProgressIndicator());
                 }
                 
                 final results = controller.results;
                 final query = controller.query.value;

                 if (query.length < 3) {
                   return Center(
                     child: Text(
                       "Type at least 3 characters", 
                       style: GoogleFonts.outfit(fontSize: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))
                     )
                   );
                 }

                 if (results.isEmpty) {
                   return Center(
                     child: Text(
                       "No results found", 
                        style: GoogleFonts.outfit(fontSize: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))
                     )
                   );
                 }

                 return Center(
                   child: ConstrainedBox(
                     constraints: const BoxConstraints(maxWidth: 800),
                     child: ListView.builder(
                       padding: const EdgeInsets.all(20),
                       itemCount: results.length,
                       itemBuilder: (context, index) {
                         final item = results[index];
                         // Item structure from API needs to be parsed
                         // Typically: {reference: 'Genesis 1:1', text: 'In the beginning...', verseId: 'GEN.1.1', ...}
                         
                         final reference = item['reference'] ?? 'Unknown';
                         final text = item['text'] ?? '';
                         final verseId = item['id'] ?? '';
                         
                         // Parse verseId to get book/chapter/verse needed for navigation?
                         // navigation format: /verses/$chapterId 
                         // verseId is usually GEN.1.1
                         // chapterId is GEN.1
                         
                         return Padding(
                           padding: const EdgeInsets.only(bottom: 16),
                           child: GestureDetector(
                             onTap: () {
                               // Navigate to verse
                               // extract chapterId
                               final parts = verseId.toString().split('.');
                               if (parts.length >= 2) {
                                 final chapterId = '${parts[0]}.${parts[1]}';
                                 Get.toNamed('/verses/$chapterId');
                               }
                             },
                             child: GlassContainer(
                               blur: 15,
                               opacity: 0.1,
                               borderRadius: 20,
                               padding: const EdgeInsets.all(16),
                               child: Column(
                                 crossAxisAlignment: CrossAxisAlignment.start,
                                 children: [
                                   Text(
                                     reference,
                                     style: GoogleFonts.outfit(
                                       fontWeight: FontWeight.bold,
                                       fontSize: 14,
                                       color: Theme.of(context).colorScheme.primary,
                                     ),
                                   ),
                                   const SizedBox(height: 8),
                                   SearchHighlightText(
                                      text,
                                      query: query,
                                      style: GoogleFonts.lora(fontSize: 16, height: 1.5),
                                      highlightStyle: GoogleFonts.lora(
                                        fontSize: 16, 
                                        height: 1.5,
                                        backgroundColor: Colors.yellow.withOpacity(0.3),
                                        fontWeight: FontWeight.bold
                                      ),
                                   )
                                 ],
                               ),
                             ),
                           ),
                         ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: 0.1);
                       },
                     ),
                   ),
                 );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
