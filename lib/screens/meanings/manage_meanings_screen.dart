import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../services/auth_service.dart';
import 'package:flutter/foundation.dart';
import '../../services/word_meanings_service.dart';
import '../../theme/theme_controller.dart';

class ManageMeaningsScreen extends StatefulWidget {
  const ManageMeaningsScreen({super.key});

  @override
  State<ManageMeaningsScreen> createState() => _ManageMeaningsScreenState();
}

class _ManageMeaningsScreenState extends State<ManageMeaningsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AuthService _auth = Get.find<AuthService>();
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _isAdmin = _auth.isAdmin.value;
    if (!_isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.snackbar('Access Denied', 'Admin only feature',
            snackPosition: SnackPosition.BOTTOM);
        Get.back();
      });
    }
  }

  Future<void> _deleteWord(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return;
    final imageUrls = List<String>.from(data['imageUrls'] ?? []);
    final word = data['word']?.toString() ?? '';

    final confirm = await Get.dialog<bool>(AlertDialog(
      title: const Text('Delete meaning?'),
      content: Text('Delete "${data['word'] ?? ''}" and its images?'),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete')),
      ],
    ));

    if (confirm != true) return;

    try {
      // Delete images from storage (best-effort)
      for (final url in imageUrls) {
        try {
          final ref = _storage.refFromURL(url);
          await ref.delete();
        } catch (e) {
          debugPrint('Failed to delete image $url: $e');
        }
      }

      // Delete document
      await doc.reference.delete();
      // Clear local cache for this word so UI (verses/meaning views) syncs
      try {
        final svc = Get.isRegistered<WordMeaningsService>()
            ? Get.find<WordMeaningsService>()
            : Get.put(WordMeaningsService());
        await svc.clearCacheForWord(word);
      } catch (e) {
        debugPrint('Failed to clear local cache for $word: $e');
      }
      Get.snackbar('Deleted', 'Meaning removed',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  void _createNew() async {
    final value = await Get.dialog<String>(AlertDialog(
      title: const Text('New word'),
      content: TextField(
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Enter new word'),
        onSubmitted: (v) => Get.back(result: v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        TextButton(
            onPressed: () => Get.back(result: null), child: const Text('OK')),
      ],
    ));

    if (value == null) return;
    final word = value.trim();
    if (word.isEmpty) return;

    // Navigate to edit screen to fill meaning and images
    Get.toNamed('/meanings/edit', arguments: {'word': word});
  }

  @override
  Widget build(BuildContext context) {
    final ThemeController themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController());

    TextStyle titleBase(TextTheme tt, double scale) {
      final base = tt.titleMedium ?? const TextStyle(fontSize: 16);
      return base.copyWith(fontWeight: FontWeight.w600, fontSize: 16 * scale);
    }

    TextStyle subtitleBase(TextTheme tt, double scale) {
      final base = tt.bodySmall ?? const TextStyle(fontSize: 14);
      return base.copyWith(
        fontStyle: FontStyle.italic,
        fontSize: 14 * scale,
        color: Theme.of(context)
            .colorScheme
            .onSurface
            .withAlpha((0.6 * 255).round()),
      );
    }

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
              color: shadowLight, offset: const Offset(-2, -2), blurRadius: 8),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Meanings'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: _createNew,
              tooltip: 'Create new meaning',
              child: const Icon(Icons.add),
            )
          : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('words').orderBy('word').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty)
            return const Center(child: Text('No meanings found'));

          final media = MediaQuery.of(context);
          final isLandscape = media.orientation == Orientation.landscape;
          final scale = themeCtrl.textScale.value;
          final hPad = isLandscape ? 24.0 : 16.0;
          final vPad = isLandscape ? 16.0 : 12.0;

          return ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            separatorBuilder: (_, __) => SizedBox(height: vPad),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>?;
              final word = data?['word']?.toString() ?? '';
              final meaning = data?['meaning']?.toString() ?? '';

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
                      child: Icon(Icons.menu_book,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(word,
                              style: titleBase(
                                  Theme.of(context).textTheme, scale)),
                          const SizedBox(height: 6),
                          Text(
                            meaning.length > 120
                                ? '${meaning.substring(0, 120)}…'
                                : meaning,
                            style: subtitleBase(
                                Theme.of(context).textTheme, scale),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => Get.toNamed('/meanings/edit',
                              arguments: {'word': word}),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _deleteWord(doc),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
