import 'package:get/get.dart';
import '../services/bible_service.dart';
import '../services/word_meanings_service.dart';
import '../services/auth_service.dart';
import '../services/verse_comments_service.dart';

class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    // AuthService is required early for splash & persistence checks
    Get.put<AuthService>(AuthService(), permanent: true);
    Get.lazyPut<BibleService>(() => BibleService(), fenix: true);
    Get.putAsync<WordMeaningsService>(() => WordMeaningsService().init(),
        permanent: true);
    Get.put<VerseCommentsService>(VerseCommentsService(), permanent: true);
  }
}
