import 'package:get/get.dart';
import '../../services/bible_service.dart';

class BooksController extends GetxController {
  final BibleService _service = Get.find<BibleService>();

  final books = <dynamic>[].obs;
  final isLoading = false.obs;
  final error = RxnString();
  final search = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBooks();
  }

  Future<void> fetchBooks() async {
    try {
      isLoading.value = true;
      final data = await _service.fetchAllBooks();
      // The API may return either a List or a Map containing a 'data' List.
      List<dynamic> list;
      if (data is List) {
        list = List<dynamic>.from(data);
      } else if (data is Map && data['data'] is List) {
        list = List<dynamic>.from(data['data']);
      } else {
        list = [];
      }
      books.value = list;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  List<dynamic> get filteredBooks {
    final q = search.value.trim().toLowerCase();
    if (q.isEmpty) return books;
    return books.where((b) {
      if (b is Map) {
        final fields = [
          b['nameLong']?.toString(),
          b['name']?.toString(),
          b['abbreviation']?.toString(),
        ];
        return fields.any((f) => (f ?? '').toLowerCase().contains(q));
      }
      return b.toString().toLowerCase().contains(q);
    }).toList();
  }
}
