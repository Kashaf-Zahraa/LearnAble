import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Models/learner_preferences.dart';

/// Lets services (focus timer, narrator) show snack bars without a context.
/// Pass it to MaterialApp(scaffoldMessengerKey: appMessengerKey).
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// One palette for the whole app. It depends on two things:
///   - dark mode (light / dark / system)
///   - the "Color Contrast" setting (Soft / Normal / Strong)
class FgPalette {
  final bool dark;
  final Color bg;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color border;
  final Color btn;
  final Color onBtn;
  final Color blue;
  final Color tint;
  final Color chipBg;
  final double borderWidth;

  const FgPalette({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.border,
    required this.btn,
    required this.onBtn,
    required this.blue,
    required this.tint,
    required this.chipBg,
    required this.borderWidth,
  });

  static FgPalette of({required bool dark, required String contrast}) {
    if (!dark) {
      switch (contrast) {
        case 'Soft':
          return const FgPalette(
            dark: false,
            bg: Color(0xFFF5F9FF),
            surface: Colors.white,
            ink: Color(0xFF3E4C6B),
            muted: Color(0xFF7C8AA5),
            border: Color(0xFFD8E6F3),
            btn: Color(0xFF6B7FD9),
            onBtn: Colors.white,
            blue: Color(0xFF5566C0),
            tint: Color(0xFFE8EBFF),
            chipBg: Color(0xFFF7FBFF),
            borderWidth: 1,
          );
        case 'Strong':
          return const FgPalette(
            dark: false,
            bg: Colors.white,
            surface: Colors.white,
            ink: Color(0xFF050B18),
            muted: Color(0xFF2B3A55),
            border: Color(0xFF1F2F8F),
            btn: Color(0xFF1F2F8F),
            onBtn: Colors.white,
            blue: Color(0xFF1F2F8F),
            tint: Color(0xFFDDE2FF),
            chipBg: Colors.white,
            borderWidth: 2.5,
          );
        default:
          return const FgPalette(
            dark: false,
            bg: Color(0xFFEEF7FF),
            surface: Colors.white,
            ink: Color(0xFF172B4D),
            muted: Color(0xFF60708F),
            border: Color(0xFFD8E6F3),
            btn: Color(0xFF4C63D9),
            onBtn: Colors.white,
            blue: Color(0xFF3145B3),
            tint: Color(0xFFE8EBFF),
            chipBg: Color(0xFFF7FBFF),
            borderWidth: 1,
          );
      }
    }

    switch (contrast) {
      case 'Soft':
        return const FgPalette(
          dark: true,
          bg: Color(0xFF101827),
          surface: Color(0xFF1E293B),
          ink: Color(0xFFCBD5E1),
          muted: Color(0xFF94A3B8),
          border: Color(0xFF334155),
          btn: Color(0xFF7C8CF0),
          onBtn: Color(0xFF0B1120),
          blue: Color(0xFFA5B4FC),
          tint: Color(0xFF2A3560),
          chipBg: Color(0xFF18233A),
          borderWidth: 1,
        );
      case 'Strong':
        return const FgPalette(
          dark: true,
          bg: Color(0xFF000000),
          surface: Color(0xFF0F172A),
          ink: Color(0xFFFFFFFF),
          muted: Color(0xFFE2E8F0),
          border: Color(0xFFCBD5E1),
          btn: Color(0xFF8FA2FF),
          onBtn: Color(0xFF0B1120),
          blue: Color(0xFFB4C0FF),
          tint: Color(0xFF2A3560),
          chipBg: Color(0xFF0F172A),
          borderWidth: 2.5,
        );
      default:
        return const FgPalette(
          dark: true,
          bg: Color(0xFF101827),
          surface: Color(0xFF1E293B),
          ink: Color(0xFFF1F5F9),
          muted: Color(0xFFCBD5E1),
          border: Color(0xFF334155),
          btn: Color(0xFF5A6EE8),
          onBtn: Colors.white,
          blue: Color(0xFF9DB0FF),
          tint: Color(0xFF2A3560),
          chipBg: Color(0xFF18233A),
          borderWidth: 1,
        );
    }
  }
}

/// Reduced-motion helper. Use it for every animation duration in the app:
///   AnimatedContainer(duration: AppMotion.d(const Duration(milliseconds: 250)))
class AppMotion {
  static bool get reduced => AppThemeController.instance.prefs.reducedMotion;
  static Duration d(Duration normal) => reduced ? Duration.zero : normal;
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

const _noTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _NoTransition(),
    TargetPlatform.iOS: _NoTransition(),
    TargetPlatform.macOS: _NoTransition(),
    TargetPlatform.windows: _NoTransition(),
    TargetPlatform.linux: _NoTransition(),
    TargetPlatform.fuchsia: _NoTransition(),
  },
);

/// Single source of truth for app theme + learner preferences.
/// Everything is saved to the device and restored on the next launch.
class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  static const String _modeKey = 'app_theme_mode';
  static const String _prefsKey = 'learner_preferences_v1';
  static const String _profileKey = 'accessibility_profile';

  ThemeMode _themeMode = ThemeMode.light;
  LearnerPreferences _prefs = const LearnerPreferences();
  String? _profile;

  FgPalette? _cached;
  String? _cachedContrast;

  ThemeMode get themeMode => _themeMode;
  LearnerPreferences get prefs => _prefs;

  /// Active accessibility profile key (vision, hearing, non_verbal,
  /// color_blind, autism, adhd) or null.
  String? get profile => _profile;

  String get modeLabel {
    switch (_themeMode) {
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System default';
      case ThemeMode.light:
        return 'Light';
    }
  }

  /// Resolved dark mode (works without a BuildContext).
  bool get isDark {
    switch (_themeMode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  FgPalette get palette {
    final dark = isDark;
    final cached = _cached;
    if (cached != null &&
        cached.dark == dark &&
        _cachedContrast == _prefs.contrast) {
      return cached;
    }
    _cachedContrast = _prefs.contrast;
    return _cached = FgPalette.of(dark: dark, contrast: _prefs.contrast);
  }

  ThemeMode _modeFromLabel(String? label) {
    switch (label) {
      case 'Dark':
        return ThemeMode.dark;
      case 'System default':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    _themeMode = _modeFromLabel(sp.getString(_modeKey));
    _profile = sp.getString(_profileKey);

    final raw = sp.getString(_prefsKey);
    if (raw != null) {
      try {
        _prefs = LearnerPreferences.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _prefs = const LearnerPreferences();
      }
    }
    LearnerPreferences.current = _prefs;
  }

  Future<void> setMode(String label) async {
    _themeMode = _modeFromLabel(label);
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_modeKey, label);
  }

  /// Use this everywhere instead of assigning LearnerPreferences.current,
  /// e.g. after login: AppThemeController.instance.updatePrefs(LearnerPreferences.forProfile(p)).
  Future<void> updatePrefs(LearnerPreferences next) async {
    _prefs = next;
    LearnerPreferences.current = next;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_prefsKey, jsonEncode(next.toMap()));
  }

  /// Applies the starting settings of an accessibility profile
  /// (null = remove the profile and go back to the defaults).
  Future<void> applyProfile(String? key) async {
    _profile = key;
    _prefs = LearnerPreferences.forProfile(key);
    LearnerPreferences.current = _prefs;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    if (key == null) {
      await sp.remove(_profileKey);
    } else {
      await sp.setString(_profileKey, key);
    }
    await sp.setString(_prefsKey, jsonEncode(_prefs.toMap()));
  }

  /// Saves the selected accessibility profile and customized preferences together.
  Future<void> applyProfileAndPrefs(
    String? key,
    LearnerPreferences next,
  ) async {
    _profile = key;
    _prefs = next;
    LearnerPreferences.current = next;
    _cached = null;
    _cachedContrast = null;

    notifyListeners();

    final sp = await SharedPreferences.getInstance();

    if (key == null) {
      await sp.remove(_profileKey);
    } else {
      await sp.setString(_profileKey, key);
    }

    await sp.setString(_prefsKey, jsonEncode(next.toMap()));
  }

  Future<void> resetAll() async {
    _profile = null;
    _themeMode = ThemeMode.light;
    _prefs = const LearnerPreferences();
    LearnerPreferences.current = _prefs;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_modeKey, 'Light');
    await sp.remove(_profileKey);
    await sp.setString(_prefsKey, jsonEncode(_prefs.toMap()));
  }

  ThemeData buildTheme(Brightness brightness) {
    final p = FgPalette.of(
      dark: brightness == Brightness.dark,
      contrast: _prefs.contrast,
    );
    final reduce = _prefs.reducedMotion;

    final scheme =
        ColorScheme.fromSeed(seedColor: p.btn, brightness: brightness).copyWith(
          primary: p.btn,
          onPrimary: p.onBtn,
          surface: p.surface,
          onSurface: p.ink,
          onSurfaceVariant: p.muted,
          outline: p.border,
          outlineVariant: p.border,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Nunito',
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      cardColor: p.surface,
      dividerColor: p.border,
      textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.tint,
      ),
      splashFactory: reduce ? NoSplash.splashFactory : null,
      pageTransitionsTheme: reduce ? _noTransitions : null,
    );
  }
}
