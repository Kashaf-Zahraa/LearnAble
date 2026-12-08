import 'package:flutter/material.dart';

import 'profile_policies.dart';

ThemeData buildAccessibleTheme(ProfilePolicy p) {
  final c = p.palette;
  final scheme = ColorScheme(
    brightness: c.brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.accent,
    onSecondary: c.onPrimary,
    error: c.incorrect,
    onError: c.onPrimary,
    surface: c.surface,
    onSurface: c.onSurface,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: c.onSurface,
      displayColor: c.onSurface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.onSurface,
    ),
    // Strong focus ring so keyboard and switch users can see where they are.
    focusColor: c.accent.withOpacity(0.35),
  );
}

/// Wrap any screen in this to apply the profile's theme and text size.
class AccessibleTheme extends StatelessWidget {
  const AccessibleTheme({
    super.key,
    required this.policy,
    required this.child,
  });

  final ProfilePolicy policy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Keep the phone's own font setting and multiply by the profile's factor.
    final scaled = mq.textScaler.scale(1) * policy.textScale;
    return Theme(
      data: buildAccessibleTheme(policy),
      child: MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(scaled)),
        child: child,
      ),
    );
  }
}
