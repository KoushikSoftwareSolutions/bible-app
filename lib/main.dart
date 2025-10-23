import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:telugu_bible_app/screens/auth/phone_login_screen.dart';
import 'utils/storage_helper.dart';
// settings_service removed from global registration; per-user request we'll expose simple FAB controls instead
// import 'controllers/theme_controller.dart';
import 'theme/theme_controller.dart';

import 'screens/books/book_screen.dart';
import 'screens/chapters/chapters_screen.dart';
import 'screens/verses/verses_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/auth/admin_screen.dart';
import 'screens/meanings/meaning_view_screen.dart';
import 'screens/meanings/meaning_edit_screen.dart';
import 'screens/users/users_screen.dart';
import 'bindings/global_bindings.dart';
import 'bindings/books_binding.dart';
import 'bindings/chapters_binding.dart';
import 'bindings/verses_binding.dart';
import 'bindings/auth_binding.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Settings screen removed; navigation to settings replaced by global FABs

void main() async {
  // Ensure bindings are initialized before calling any platform channels
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  try {
    await GetStorage.init();
    StorageHelper.isAvailable = true;
    debugPrint('getstorage initialized');
  } catch (e) {
    debugPrint('GetStorage.init() failed: $e');
    StorageHelper.isAvailable = false;
  }

  // Previously we initialized a settings service here; per request we won't register it globally.

  // Ensure ThemeController is available and loaded (persists its own values)
  final themeController = Get.put(ThemeController());

  runApp(MyApp(themeController: themeController));
}

class MyApp extends StatelessWidget {
  final ThemeController themeController;

  const MyApp({super.key, required this.themeController});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // Ensure ThemeController is available (defensive: register if missing)
    // final themeCtrl = Get.isRegistered<ThemeController>()
    //     ? Get.find<ThemeController>()
    //     : Get.put(ThemeController());
    // // Define base themes and high-contrast variants
    // final baseLight = ThemeData(
    //   colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
    //   useMaterial3: true,
    // );
    // final baseDark = ThemeData.dark();

    // final highContrastLight = baseLight.copyWith(
    //   colorScheme: baseLight.colorScheme.copyWith(
    //     primary: Colors.black,
    //     onPrimary: Colors.white,
    //     surface: Colors.white,
    //     onSurface: Colors.black,
    //   ),
    //   textTheme: baseLight.textTheme
    //       .apply(bodyColor: Colors.black, displayColor: Colors.black)
    //       .copyWith(),
    // );

    // final highContrastDark = baseDark.copyWith(
    //   colorScheme: baseDark.colorScheme.copyWith(
    //     primary: Colors.white,
    //     onPrimary: Colors.black,
    //     surface: Colors.black,
    //     onSurface: Colors.white,
    //   ),
    //   textTheme: baseDark.textTheme
    //       .apply(bodyColor: Colors.white, displayColor: Colors.white)
    //       .copyWith(),
    // );

    return Obx(() {
      // final useHigh = themeCtrl.highContrast.value;
      // final lightTheme = useHigh ? highContrastLight : baseLight;
      // final darkTheme = useHigh ? highContrastDark : baseDark;

      return GetMaterialApp(
        title: 'Telugu Bible App',
        debugShowCheckedModeBanner: false,
        initialBinding: GlobalBindings(),
        theme: themeController.lightTheme,
        darkTheme: themeController.darkTheme,
        themeMode: themeController.theme,
        // Rebuild when textScale changes
        // builder: (context, child) {
        //   final scale = themeCtrl.textScale.value;
        //   // ignore: deprecated_member_use
        //   final media = MediaQuery.of(context)
        //       .copyWith(textScaler: TextScaler.linear(scale));
        //   final content = child ?? const SizedBox();
        //   return MediaQuery(data: media, child: content);
        // },
        initialRoute: '/login/user',
        getPages: [
          GetPage(
            name: '/auth',
            page: () => const AuthScreen(),
            binding: AuthBinding(),
          ),
          GetPage(
            name: '/login/admin',
            page: () => const AdminScreen(),
            binding: AuthBinding(),
          ),
          GetPage(
            name: '/login/user',
            page: () => const PhoneLoginScreen(),
            binding: AuthBinding(),
          ),
          GetPage(
            name: '/books',
            page: () => const BookScreen(),
            binding: BooksBinding(),
          ),
          // Chapters route expects a bookId parameter: /chapters/:bookId
          GetPage(
            name: '/chapters/:bookId',
            page: () => const ChaptersScreen(),
            binding: ChaptersBinding(),
          ),
          // Verses route expects a chapterId parameter: /verses/:chapterId
          GetPage(
            name: '/verses/:chapterId',
            page: () => const VersesScreen(),
            binding: VersesBinding(),
          ),
          // Settings route removed temporarily
          GetPage(
            name: '/meanings/view',
            page: () => MeaningViewScreen(word: Get.arguments['word']),
            binding: AuthBinding(),
          ),
          GetPage(
            name: '/meanings/edit',
            page: () => MeaningEditScreen(word: Get.arguments['word']),
            binding: AuthBinding(),
          ),
          GetPage(
            name: '/users',
            page: () => const UsersScreen(),
            binding: AuthBinding(),
          ),
        ],
      );
    });
  }
}
