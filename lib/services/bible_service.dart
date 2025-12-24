import 'package:dio/dio.dart';
import '../utils/cache_helper.dart';

class BibleService {
  static const headers = {
    'Content-Type': 'application/json',
    'api-key': 'a3f76945b3af853e6afe68e81ce3b09e'
  };
  final Dio _dio = Dio(BaseOptions(
      baseUrl: 'https://api.scripture.api.bible/v1/bibles/5b835ce16a1703ff-01',
      headers: headers));

  // fetch all books
  Future<dynamic> fetchAllBooks() async {
    const cacheKey = 'books_all';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;
    final response = await _dio.get('/books');
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 6));
    return response.data;
  }

  // fetch books by id
  Future<dynamic> fetchBookById(String bookId) async {
    final cacheKey = 'book_$bookId';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;
    final response = await _dio.get('/books/$bookId');
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 6));
    return response.data;
  }

  // fetch chapters by book id
  Future<dynamic> fetchAllChapters(String bookId) async {
    final cacheKey = 'chapters_book_$bookId';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;
    final response = await _dio.get('/books/$bookId/chapters');
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 2));
    return response.data;
  }

  // fetch chapter by id
  Future<dynamic> fetchChapterById(String chapterId) async {
    final cacheKey = 'chapter_$chapterId';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;
    final response = await _dio.get('/chapters/$chapterId');
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 2));
    return response.data;
  }

  /// Fetch a chapter and request content using the API's query parameters.
  /// contentType: 'html' | 'json' | 'text' (default 'json' for structured content)
  Future<dynamic> fetchChapterWithContent(
    String chapterId, {
    String contentType = 'json',
    bool includeNotes = false,
    bool includeTitles = true,
    bool includeChapterNumbers = false,
    bool includeVerseNumbers = true,
    bool includeVerseSpans = false,
  }) async {
    final qp = <String, dynamic>{
      'content-type': contentType,
      'include-notes': includeNotes,
      'include-titles': includeTitles,
      'include-chapter-numbers': includeChapterNumbers,
      'include-verse-numbers': includeVerseNumbers,
      'include-verse-spans': includeVerseSpans,
    };

    final cacheKey = CacheHelper.buildKey('chapter_content_$chapterId', qp);
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;

    final response =
        await _dio.get('/chapters/$chapterId', queryParameters: qp);
    // Content can change if API updates; keep a shorter TTL
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 1));
    return response.data;
  }

  // fetch verse by id
  Future<dynamic> fetchVerseById(String verseId) async {
    final cacheKey = 'verse_$verseId';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;
    final response = await _dio.get('/verses/$verseId');
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 6));
    return response.data;
  }

  /// Returns the number of verses in a chapter using the verses endpoint.
  Future<int> getVerseCount(String chapterId) async {
    try {
      final resp = await fetchAllVerses(chapterId, includeContent: false);
      if (resp is Map && resp['data'] is List) {
        return (resp['data'] as List).length;
      }
      if (resp is List) return resp.length;
      return 0;
    } catch (_) {
      return 0;
    }
  }

  // fetch verses by chapter id. If includeContent is true, request content include (depends on API support).
  Future<dynamic> fetchAllVerses(String chapterId,
      {bool includeContent = true}) async {
    final qp = includeContent ? {'include': 'content'} : null;
    final cacheKey = CacheHelper.buildKey('verses_chapter_$chapterId', qp);
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;

    final path = includeContent
        ? '/chapters/$chapterId/verses?include=content'
        : '/chapters/$chapterId/verses';
    final response = await _dio.get(path);
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(hours: 2));
    return response.data;
  }
  // search verses
  Future<dynamic> search(String query, {int offset = 0, int limit = 20}) async {
    final cacheKey = 'search_${query}_${offset}_$limit';
    final cached = CacheHelper.read(cacheKey);
    if (cached != null) return cached;

    final response = await _dio.get('/search', queryParameters: {
      'query': query,
      'offset': offset,
      'limit': limit,
    });
    
    CacheHelper.write(cacheKey, response.data, ttl: const Duration(minutes: 30));
    return response.data;
  }
}
