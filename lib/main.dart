
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'Screens/SplashScreen.dart';
import 'Widgets/app_widgets.dart';
import 'Widgets/app_sizes.dart';
import 'Widgets/app_theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AppThemeController.instance.load();

  runApp(const LearnAbleApp());
}

class LearnAbleApp extends StatelessWidget {
  const LearnAbleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemeController.instance,
      builder: (context, child) {
        return MaterialApp(
          title: 'LearnAble',
          debugShowCheckedModeBanner: false,

          themeMode: AppThemeController.instance.themeMode,

          builder: (context, child) {
            Sz.init(context);
            return child!;
          },

          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Nunito',
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: AppColors.background,
          ),

          darkTheme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Nunito',
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF101827),
            cardColor: const Color(0xFF1E293B),
          ),

          home: const SplashScreen(),
        );
      },
    );
  }
}
