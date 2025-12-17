import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class VerseCommentsService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache for verse comments
  final _commentsCache = <String, String>{}.obs;
  final version = 0.obs; // increment to trigger UI updates

  /// Get comment for a specific verse
  /// verseKey should be in format: "bookId.chapterNumber.verseNumber"
  /// e.g., "GEN.1.1" for Genesis chapter 1 verse 1
  Future<String?> getComment(String verseKey) async {
    try {
      // Check cache first
      if (_commentsCache.containsKey(verseKey)) {
        return _commentsCache[verseKey];
      }

      // Fetch from Firestore
      final doc =
          await _firestore.collection('verse_comments').doc(verseKey).get();

      if (doc.exists) {
        final comment = doc.data()?['comment'] as String?;
        if (comment != null && comment.isNotEmpty) {
          _commentsCache[verseKey] = comment;
          return comment;
        }
      }
      return null;
    } catch (e) {
      print('Error fetching comment for $verseKey: $e');
      return null;
    }
  }

  /// Save or update comment for a verse
  Future<bool> saveComment(String verseKey, String comment) async {
    try {
      final trimmedComment = comment.trim();

      if (trimmedComment.isEmpty) {
        // Delete the comment if empty
        await _firestore.collection('verse_comments').doc(verseKey).delete();
        _commentsCache.remove(verseKey);
      } else {
        // Save the comment
        await _firestore.collection('verse_comments').doc(verseKey).set({
          'comment': trimmedComment,
          'updatedAt': FieldValue.serverTimestamp(),
          'verseKey': verseKey,
        });
        _commentsCache[verseKey] = trimmedComment;
      }

      version.value++; // Trigger UI updates
      return true;
    } catch (e) {
      print('Error saving comment for $verseKey: $e');
      return false;
    }
  }

  /// Preload comments for multiple verses
  Future<void> preloadComments(List<String> verseKeys) async {
    try {
      // Filter out keys already in cache
      final keysToFetch =
          verseKeys.where((key) => !_commentsCache.containsKey(key)).toList();

      if (keysToFetch.isEmpty) return;

      // Firestore 'in' query supports up to 10 items, so batch them
      const batchSize = 10;
      for (var i = 0; i < keysToFetch.length; i += batchSize) {
        final batch = keysToFetch.skip(i).take(batchSize).toList();

        final snapshot = await _firestore
            .collection('verse_comments')
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        for (final doc in snapshot.docs) {
          final comment = doc.data()['comment'] as String?;
          if (comment != null && comment.isNotEmpty) {
            _commentsCache[doc.id] = comment;
          }
        }
      }
    } catch (e) {
      print('Error preloading comments: $e');
    }
  }

  /// Check if a verse has a comment in cache
  bool hasCommentInCache(String verseKey) {
    return _commentsCache.containsKey(verseKey) &&
        _commentsCache[verseKey]!.isNotEmpty;
  }

  /// Get cached comment without fetching
  String? getCachedComment(String verseKey) {
    return _commentsCache[verseKey];
  }

  /// Clear the cache (useful for refresh)
  void clearCache() {
    _commentsCache.clear();
    version.value++;
  }
}
