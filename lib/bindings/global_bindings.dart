import 'package:get/get.dart';
import '../services/bible_service.dart';
import '../services/word_meanings_service.dart';

class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BibleService>(() => BibleService(), fenix: true);
    Get.putAsync<WordMeaningsService>(() => WordMeaningsService().init(), permanent: true);
  }
}
