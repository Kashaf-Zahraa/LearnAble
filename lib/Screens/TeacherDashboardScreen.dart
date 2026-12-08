import 'package:flutter/widgets.dart';
import 'AdultDashboardScreen.dart';

/// Teacher-specific entry point; shared dashboard widgets keep the design consistent.
class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const AdultDashboardScreen(role: 'teacher');
}
