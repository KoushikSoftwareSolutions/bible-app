import 'dart:convert';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../utils/storage_helper.dart';
import '../../services/bible_service.dart';
import '../../services/verse_comments_service.dart';
import '../../models/verse.dart';

class VersesController extends GetxController {
  final BibleService _service = Get.find<BibleService>();
  late final VerseCommentsService _commentsService;

  final verses = <Verse>[].obs;
  final isLoading = false.obs;
  final error = RxnString();
  final search = ''.obs;

  String? chapterId;
  late final GetStorage _storage;

  @override
  void onInit() {
    super.onInit();
    _commentsService = Get.isRegistered<VerseCommentsService>()
        ? Get.find<VerseCommentsService>()
        : Get.put(VerseCommentsService());
    _storage = GetStorage();
    chapterId = Get.parameters['chapterId'] ?? Get.arguments as String?;
    if (chapterId != null) {
      // load cached verses if present
      if (StorageHelper.isAvailable) {
        final cached = _storage.read('chapter_$chapterId');
        if (cached is List) {
          try {
            final plain = List<dynamic>.from(cached);
            final loaded = plain
                .map((e) => Verse.fromMap(Map<String, dynamic>.from(e)))
                .toList();

            // remove consecutive duplicates on load
            final filtered = <Verse>[];
            String? lastNorm;
            for (final v in loaded) {
              final norm = _normalizeForCompare(v.text);
              if (lastNorm == null || norm != lastNorm) {
                filtered.add(v);
                lastNorm = norm;
              }
            }
            verses.value = filtered;
          } catch (_) {
            // ignore cache parsing errors
          }
        }
      }

      fetchVerses(chapterId!);
    } else {
      error.value = 'Missing chapterId';
    }
  }

  // Normalize text for deduplication comparisons
  String _normalizeForCompare(String s) {
    var t = s.trim();
    t = t.replaceAll(RegExp(r'\s+'), ' ');
    t = t.replaceAll(RegExp(r'[.,;:\-—()"\[\]]'), '');
    return t.toLowerCase();
  }

  // Remove duplicate consecutive lines within a paragraph
  String _dedupeLines(String txt) {
    final lines = txt
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';
    final out = <String>[];
    String? lastNorm;
    for (final line in lines) {
      final norm = _normalizeForCompare(line);
      if (lastNorm == null || norm != lastNorm) {
        out.add(line);
        lastNorm = norm;
      }
    }
    return out.join('\n\n');
  }

  Future<void> fetchVerses(String chapterId) async {
    try {
      isLoading.value = true;

      final chapterResp = await _service.fetchChapterWithContent(
        chapterId,
        contentType: 'json',
        includeNotes: false,
        includeTitles: true,
        includeChapterNumbers: false,
        includeVerseNumbers: true,
        includeVerseSpans: false,
      );

      List<dynamic> contentNodes = [];
      Map<String, dynamic>? chapter;
      if (chapterResp is Map && chapterResp['data'] != null) {
        if (chapterResp['data'] is Map) {
          chapter = Map<String, dynamic>.from(chapterResp['data']);
        }
        if (chapter != null && chapter['content'] is List) {
          contentNodes = List<dynamic>.from(chapter['content']);
        } else if (chapter != null && chapter['content'] is String) {
          // try to decode JSON string
          try {
            final decoded = jsonDecode(chapter['content']);
            if (decoded is List) {
              contentNodes = decoded;
            } else {
              contentNodes = [chapter['content']];
            }
          } catch (_) {
            contentNodes = [chapter['content']];
          }
        }
      }

      final parsed = Verse.parseFromContentNodes(contentNodes);

      List<Verse> finalVerses = [];

      if (parsed.isEmpty) {
        // Build one Verse per <para> node and dedupe lines
        final paraVerses = <Verse>[];
        var idx = 0;
        for (final n in contentNodes) {
          if (n is Map && n['name'] == 'para') {
            String style = '';
            if (n['attrs'] is Map && n['attrs']['style'] != null) {
              style = n['attrs']['style'].toString();
            }
            final buf = StringBuffer();
            if (n['items'] is List) {
              for (final item in n['items']) {
                if (item is Map && item['text'] != null) {
                  buf.write(item['text'].toString());
                  buf.write('\n');
                } else if (item is String) {
                  buf.write(item);
                  buf.write('\n');
                }
              }
            }
            var text = buf.toString().trim();
            text = _dedupeLines(text).trim();
            if (text.isNotEmpty) {
              paraVerses.add(Verse(
                  id: '${chapterId}_para_$idx', reference: style, text: text));
              idx++;
            }
          }
        }

        // remove consecutive duplicate paragraphs by normalized text
        final filtered = <Verse>[];
        String? lastNorm;
        for (final v in paraVerses) {
          final norm = _normalizeForCompare(v.text);
          if (lastNorm == null || norm != lastNorm) {
            filtered.add(v);
            lastNorm = norm;
          }
        }

        if (filtered.isNotEmpty) {
          finalVerses = filtered;
        } else {
          final blob = contentNodes.map((e) => e.toString()).join('\n\n');
          final refVal = chapter != null
              ? (chapter['reference']?.toString() ??
                  chapter['number']?.toString() ??
                  chapterId)
              : chapterId;
          finalVerses = [Verse(id: chapterId, reference: refVal, text: blob)];
        }
      } else {
        finalVerses = parsed;
      }

      // expose to UI
      verses.value = finalVerses;

      // Preload comments for all verses
      _preloadComments(finalVerses);

      // cache parsed if storage is available
      if (StorageHelper.isAvailable) {
        try {
          final toCache = finalVerses.map((v) => v.toMap()).toList();
          _storage.write('chapter_$chapterId', toCache);
        } catch (_) {
          // ignore cache write errors
        }
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshVerses() async {
    if (chapterId != null) await fetchVerses(chapterId!);
  }

  List<Verse> get filteredVerses {
    final q = search.value.trim().toLowerCase();
    if (q.isEmpty) return verses;
    return verses.where((v) {
      final hay = '${v.reference} ${v.text}'.toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  /// Preload comments for all verses
  void _preloadComments(List<Verse> verses) {
    final verseKeys = verses
        .where((v) => _isRegularVerse(v.reference))
        .map((v) => _buildVerseKey(v))
        .where((key) => key != null)
        .cast<String>()
        .toList();

    if (verseKeys.isNotEmpty) {
      _commentsService.preloadComments(verseKeys);
    }
  }

  /// Build verse key for Firestore (format: "bookId.chapterNumber.verseNumber" or "bookId.chapterNumber.styleCode")
  String? _buildVerseKey(Verse verse) {
    if (chapterId == null) return null;

    // Extract verse number or style code from reference
    final ref = verse.reference;

    // Check if it's a numeric verse number
    if (RegExp(r'^\d+$').hasMatch(ref)) {
      // chapterId format is usually "bookId.chapterNumber"
      return '$chapterId.$ref';
    }

    // Check if it's an intro chapter style code (mt, is, ip, io1, etc.)
    if (ref == 'mt' || ref == 'is' || ref == 'ip' || ref.startsWith('io')) {
      // Use the verse ID for intro chapters to ensure uniqueness
      return '${verse.id}';
    }

    return null;
  }

  /// Check if reference is a regular verse number or intro chapter style code
  bool _isRegularVerse(String reference) {
    // Include numeric verse numbers
    if (RegExp(r'^\d+$').hasMatch(reference)) return true;

    // Include intro chapter style codes
    if (reference == 'mt' ||
        reference == 'is' ||
        reference == 'ip' ||
        reference.startsWith('io')) {
      return true;
    }

    return false;
  }

  /// Get verse key for a specific verse (public for UI use)
  String? getVerseKey(Verse verse) {
    return _buildVerseKey(verse);
  }
}
