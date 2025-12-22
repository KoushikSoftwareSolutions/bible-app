import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

class WordMeaningsService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache to store words that have meanings to avoid repeated Firestore queries
  final Map<String, bool> _wordCache = {};
  final Map<String, Map<String, dynamic>> _fullWordCache = {};
  final RxInt _version = 0.obs;
  final RxBool _isInitialized = false.obs;

  // Getter for reactive updates
  RxInt get version => _version;
  RxBool get isInitialized => _isInitialized;

  Future<WordMeaningsService> init() async {
    await _loadAllWords();
    return this;
  }

  // Load all words from Firestore and cache them
  Future<void> _loadAllWords() async {
    try {
      debugPrint('Loading all words from Firestore...');
      final querySnapshot = await _firestore.collection('words').get();

      _wordCache.clear();
      _fullWordCache.clear();

      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final word = data['word']?.toString() ?? '';
        if (word.isNotEmpty) {
          _wordCache[word] = true;
          _fullWordCache[word] = data;
        }
      }

      debugPrint('Loaded ${_wordCache.length} words into cache');
      _isInitialized.value = true;
      _version.value++;
    } catch (e) {
      debugPrint('Error loading all words: $e');
      _isInitialized.value =
          true; // Still mark as initialized to prevent blocking
    }
  }

  // Check if a word has a meaning (now uses cache)
  Future<bool> hasMeaning(String word) async {
    // If not initialized yet, wait for initialization
    if (!_isInitialized.value) {
      await waitForInitialization();
    }

    // Check cache first
    return _wordCache[word] ?? false;
  }

  // Batch check multiple words for meanings (now uses cache)
  Future<Map<String, bool>> hasMeanings(List<String> words) async {
    // If not initialized yet, wait for initialization
    if (!_isInitialized.value) {
      await waitForInitialization();
    }

    final Map<String, bool> results = {};

    // All words are now in cache, so just check cache
    for (final word in words) {
      results[word] = _wordCache[word] ?? false;
    }

    return results;
  }

  // Get meaning for a word (now uses cache)
  Future<String?> getMeaning(String word) async {
    // If not initialized yet, wait for initialization
    if (!_isInitialized.value) {
      await waitForInitialization();
    }

    final data = _fullWordCache[word];
    return data?['meaning']?.toString();
  }

  // Get image URLs for a word (now uses cache)
  Future<List<String>> getImageUrls(String word) async {
    // If not initialized yet, wait for initialization
    if (!_isInitialized.value) {
      await waitForInitialization();
    }

    final data = _fullWordCache[word];
    if (data != null) {
      return List<String>.from(data['imageUrls'] ?? []);
    }
    return [];
  }

  // Wait for initialization to complete
  Future<void> waitForInitialization() async {
    while (!_isInitialized.value) {
      await Future.delayed(const Duration(milliseconds: 50));
    }
  }

  // Clear cache and reload all words (useful when meanings are updated)
  Future<void> refreshCache() async {
    await _loadAllWords();
  }

  // Clear cache for a specific word and reload from Firestore
  Future<void> clearCacheForWord(String word) async {
    _wordCache.remove(word);
    _fullWordCache.remove(word);

    // Reload the specific word from Firestore
    try {
      final querySnapshot = await _firestore
          .collection('words')
          .where('word', isEqualTo: word)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data();
        _wordCache[word] = true;
        _fullWordCache[word] = data;
      } else {
        _wordCache[word] = false;
        _fullWordCache.remove(word);
      }
    } catch (e) {
      debugPrint('Error refreshing word "$word": $e');
      _wordCache[word] = false;
      _fullWordCache.remove(word);
    }

    _version.value++;
  }

  // Preload meanings for a list of words (now just returns from cache)
  Future<void> preloadMeanings(List<String> words) async {
    // If not initialized yet, wait for initialization
    if (!_isInitialized.value) {
      await waitForInitialization();
    }
    // All words are already in cache, so no need to do anything
  }

  // Check if a word has meaning in cache (synchronous)
  bool hasMeaningInCache(String word) {
    return _wordCache[word] ?? false;
  }

  // Get total number of words in cache
  int get cacheSize => _wordCache.length;

  // Check if service is ready
  bool get isReady => _isInitialized.value;
}
