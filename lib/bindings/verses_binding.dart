import 'package:get/get.dart';
import '../screens/verses/verses_controller.dart';

class VersesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<VersesController>(() => VersesController());
  }
}
