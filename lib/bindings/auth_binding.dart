import 'package:get/get.dart';
import 'package:telugu_bible_app/screens/auth/auth_controller.dart';
import 'package:telugu_bible_app/services/auth_service.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    // Initialize AuthService synchronously first, then call init
    Get.put(AuthService(), permanent: true);
    Get.put(AuthController());
  }
}
