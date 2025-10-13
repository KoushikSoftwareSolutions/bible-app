import 'package:get/get.dart';
import '../services/bible_service.dart';

class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BibleService>(() => BibleService(), fenix: true);
  }
}
