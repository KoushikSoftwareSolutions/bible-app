import 'package:get/get.dart';
import '../../services/bible_service.dart';

class ChaptersController extends GetxController {
  final BibleService _service = Get.find<BibleService>();

  final chapters = <dynamic>[].obs;
  final isLoading = false.obs;
  final error = RxnString();
  final search = ''.obs;

  String? bookId;

  @override
  void onInit() {
    super.onInit();
    // Expect bookId from route parameters
    bookId = Get.parameters['bookId'] ?? Get.arguments as String?;
    if (bookId != null) {
      fetchChapters(bookId!);
    } else {
      error.value = 'Missing bookId';
    }
  }

  Future<void> fetchChapters(String bookId) async {
    try {
      isLoading.value = true;
      final data = await _service.fetchAllChapters(bookId);
      List<dynamic> list;
      if (data is List) {
        list = List<dynamic>.from(data);
      } else if (data is Map && data['data'] is List) {
        list = List<dynamic>.from(data['data']);
      } else {
        list = [];
      }
      chapters.value = list;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  List<dynamic> get filteredChapters {
    final q = search.value.trim().toLowerCase();
    if (q.isEmpty) return chapters;
    return chapters.where((c) {
      if (c is Map) {
        final fields = [
          c['reference']?.toString(),
          c['id']?.toString(),
          c['number']?.toString(),
        ];
        return fields.any((f) => (f ?? '').toLowerCase().contains(q));
      }
      return c.toString().toLowerCase().contains(q);
    }).toList();
  }
}
