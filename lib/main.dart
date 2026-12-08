import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'firebase_options.dart';
import 'Screens/SplashScreen.dart';
import 'Widgets/app_sizes.dart';
import 'Widgets/app_theme_controller.dart';
import 'Widgets/learner_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Loads dark mode + all learner preferences saved on this device.
  await AppThemeController.instance.load();

  runApp(const LearnAbleApp());
}

class LearnAbleApp extends StatelessWidget {
  const LearnAbleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppThemeController.instance;

    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final p = c.prefs;

        return MaterialApp(
          title: 'LearnAble',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: appMessengerKey,

          themeMode: c.themeMode,
          theme: c.buildTheme(Brightness.light),
          darkTheme: c.buildTheme(Brightness.dark),
          themeAnimationDuration: AppMotion.d(
            const Duration(milliseconds: 200),
          ),

          builder: (context, child) {
            Sz.init(context);

            // Text Size + Reduced Motion apply to every screen from here.
            final mq = MediaQuery.of(context);
            final systemScale = mq.textScaler.scale(1.0);

            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(
                  (systemScale * p.textScale).clamp(0.8, 2.2),
                ),
                disableAnimations: mq.disableAnimations || p.reducedMotion,
              ),
              child: _AppRoot(child: child!),
            );
          },

          home: const SplashScreen(),
        );
      },
    );
  }
}

/// Sits above the Navigator. It:
///  1. shows the global caption bar, and
///  2. rebuilds every open screen when a setting changes, so screens that read
///     colors from `Fg` (dark mode / contrast) update instantly (state is kept).
class _AppRoot extends StatefulWidget {
  final Widget child;
  const _AppRoot({required this.child});

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> with WidgetsBindingObserver {
  final _c = AppThemeController.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_onChange);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_c.themeMode == ThemeMode.system) _onChange();
  }

  void _onChange() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rebuildAll();
      });
    } else {
      _rebuildAll();
    }
  }

  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        const Positioned(
          left: 12,
          right: 12,
          bottom: 92,
          child: IgnorePointer(child: CaptionOverlay()),
        ),
      ],
    );
  }
}
