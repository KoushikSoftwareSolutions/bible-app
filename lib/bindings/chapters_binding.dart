import 'package:get/get.dart';
import '../screens/chapters/chapters_controller.dart';

class ChaptersBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ChaptersController>(() => ChaptersController());
  }
}
