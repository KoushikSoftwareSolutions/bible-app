import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'storage_helper.dart';

class MeaningsService extends GetxService {
  static const _storageKey = 'meanings_v2';
  final GetStorage _box = GetStorage();

  // In-memory map: { verseId: { normalizedWord: { 'meaning': string, 'images': [base64,...] } } }
  final Map<String, Map<String, Map<String, dynamic>>> _store = {};
  // reactive version counter to notify UI of changes
  final RxInt version = 0.obs;

  Future<MeaningsService> init() async {
    // Load from persistent storage if available
    if (StorageHelper.isAvailable) {
      final raw = _box.read(_storageKey);
      if (raw is Map) {
        raw.forEach((k, v) {
          try {
            final verseId = k.toString();
            if (v is Map) {
              final inner = <String, Map<String, dynamic>>{};
              v.forEach((wk, wv) {
                try {
                  if (wv is Map) {
                    final meaning = wv['meaning']?.toString() ?? '';
                    final imgs = <String>[];
                    if (wv['images'] is List) {
                      for (final it in wv['images']) {
                        if (it != null) imgs.add(it.toString());
                      }
                    }
                    inner[wk.toString()] = {'meaning': meaning, 'images': imgs};
                  } else if (wv is String) {
                    // migration: older v1 stored plain meaning string
                    inner[wk.toString()] = {
                      'meaning': wv,
                      'images': <String>[]
                    };
                  }
                } catch (_) {}
              });
              _store[verseId] = inner;
            }
          } catch (_) {}
        });
      }
    }
    return this;
  }

  String _normalize(String s) {
    var t = s.trim();
    t = t.replaceAll(RegExp(r'\s+'), ' ');
    t = t.replaceAll(RegExp(r'[.,;:\-—()"\[\]]'), '');
    return t.toLowerCase();
  }

  Map<String, Map<String, dynamic>> _mapForVerse(String verseId) {
    return _store.putIfAbsent(verseId, () => <String, Map<String, dynamic>>{});
  }

  Map<String, dynamic>? getEntry(String verseId, String word) {
    final m = _store[verseId];
    if (m == null) return null;
    return m[_normalize(word)];
  }

  String? getMeaning(String verseId, String word) {
    final e = getEntry(verseId, word);
    if (e == null) return null;
    return e['meaning']?.toString();
  }

  List<String> getImages(String verseId, String word) {
    final e = getEntry(verseId, word);
    if (e == null) return <String>[];
    final imgs = e['images'];
    if (imgs is List) return imgs.map((i) => i.toString()).toList();
    return <String>[];
  }

  Map<String, Map<String, dynamic>> getMeaningsForVerse(String verseId) {
    return Map.unmodifiable(_mapForVerse(verseId));
  }

  Future<void> saveEntry(String verseId, String word, String meaning,
      [List<String>? base64Images]) async {
    final m = _mapForVerse(verseId);
    final k = _normalize(word);
    if (meaning.trim().isEmpty &&
        (base64Images == null || base64Images.isEmpty)) {
      m.remove(k);
    } else {
      m[k] = {
        'meaning': meaning,
        'images': base64Images ?? getImages(verseId, word)
      };
    }
    if (StorageHelper.isAvailable) {
      try {
        await _box.write(_storageKey, _store);
      } catch (_) {}
    }
    // notify listeners
    version.value++;
  }

  Future<void> removeEntry(String verseId, String word) async {
    final m = _store[verseId];
    if (m == null) return;
    m.remove(_normalize(word));
    if (StorageHelper.isAvailable) {
      try {
        await _box.write(_storageKey, _store);
      } catch (_) {}
    }
    version.value++;
  }
}
