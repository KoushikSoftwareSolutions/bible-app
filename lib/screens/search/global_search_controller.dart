import 'package:get/get.dart';
import '../../services/bible_service.dart';

class GlobalSearchController extends GetxController {
  final BibleService _service = Get.find<BibleService>();

  final RxList<dynamic> results = <dynamic>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxString query = ''.obs;
  
  // Debounce search
  Worker? _debounceWorker;

  @override
  void onInit() {
    super.onInit();
    // Use debounce to prevent API spam
    _debounceWorker = debounce(query, (val) {
      if (val.isNotEmpty && val.length > 2) {
        performSearch(val);
      } else {
        results.clear();
      }
    }, time: const Duration(milliseconds: 800));
  }

  @override
  void onClose() {
    _debounceWorker?.dispose();
    super.onClose();
  }

  Future<void> performSearch(String q) async {
    try {
      isLoading.value = true;
      error.value = '';
      
      final data = await _service.search(q);
      
      if (data != null && data['data'] != null) {
        final raw = data['data'];
        if (raw is Map && raw['verses'] is List) {
           results.value = List<dynamic>.from(raw['verses']);
        } else if (raw is List) {
           results.value = raw;
        } else {
           results.clear();
        }
      } else {
        results.clear();
      }
    } catch (e) {
      error.value = 'Failed to search: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }
}
