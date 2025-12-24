import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../screens/search/global_search_controller.dart';
import 'glass_container.dart';
import 'search_highlight_text.dart';

class GlobalSearchResultsList extends StatelessWidget {
  final String query;
  
  const GlobalSearchResultsList({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<GlobalSearchController>() 
      ? Get.find<GlobalSearchController>() 
      : Get.put(GlobalSearchController());

    // Trigger search if query changed or if it's the first time
    // We use a simplified logic here: just update the query in the controller
    // The controller's debounce will handle the fetch
    if (query != controller.query.value) {
       controller.query.value = query;
       // Force immediate search if we want, but controller has debounce in worker
       // Let's rely on controller's reactive cycle
    }

    return Obx(() {
       if (controller.isLoading.value) {
         return const Center(child: CircularProgressIndicator());
       }
       
       final results = controller.results;
       
       if (query.length < 3) {
         return Center(
           child: Text(
             "Type at least 3 characters to search entire Bible", 
             textAlign: TextAlign.center,
             style: GoogleFonts.outfit(fontSize: 16, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))
           )
         );
       }

       if (results.isEmpty) {
         return Center(
           child: Text(
             "No matching verses found", 
              style: GoogleFonts.outfit(fontSize: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))
           )
         );
       }

       return ListView.builder(
         padding: const EdgeInsets.fromLTRB(20, 0, 20, 80), // Bottom padding for FAB/etc
         itemCount: results.length,
         itemBuilder: (context, index) {
           final item = results[index];
           final reference = item['reference'] ?? 'Unknown';
           final text = item['text'] ?? '';
           final verseId = item['id'] ?? '';
           
           return Padding(
             padding: const EdgeInsets.only(bottom: 16),
             child: GestureDetector(
               onTap: () {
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
                        style: GoogleFonts.lora(
                          fontSize: 16, 
                          height: 1.5,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                        ),
                        highlightStyle: GoogleFonts.lora(
                          fontSize: 16, 
                          height: 1.5,
                          backgroundColor: Colors.yellow.withOpacity(0.3),
                          color: Colors.black87,
                          fontWeight: FontWeight.bold
                        ),
                     )
                   ],
                 ),
               ),
             ),
           ).animate().fadeIn(delay: (30 * index).ms).slideX(begin: 0.1);
         },
       );
    });
  }
}
