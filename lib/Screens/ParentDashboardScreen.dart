import 'package:flutter/widgets.dart';
import 'AdultDashboardScreen.dart';

/// Parent-specific entry point; shared dashboard widgets keep the design consistent.
class ParentDashboardScreen extends StatelessWidget {
  const ParentDashboardScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const AdultDashboardScreen(role: 'parent');
}
