import 'package:get/get.dart';
import '../screens/books/books_controller.dart';

class BooksBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BooksController>(() => BooksController());
  }
}
