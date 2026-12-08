import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Models/learner_profile.dart';
import '../Models/subject.dart';
import '../Services/api_service.dart';
import '../Services/auth_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/screen_shell.dart';
import 'CreateLearnerProfileScreen.dart';
import 'ParentDashboardScreen.dart';
import 'TeacherDashboardScreen.dart';
import 'MainShell.dart';
import 'SignUpScreen.dart';

class LoginScreen extends StatefulWidget {
  /// 'learner', 'parent' ya 'teacher'
  final String role;

  /// Naye learner (jis ki profile abhi nahi bani) ke liye agli screen.
  final WidgetBuilder? nextBuilder;

  const LoginScreen({super.key, this.role = 'parent', this.nextBuilder});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();
  bool _loading = false;

  bool get _isLearner => widget.role == 'learner';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await _auth.login(
        email: _email.text,
        password: _password.text,
      );

      final dn = user?.displayName?.trim() ?? '';
      final name = dn.isNotEmpty ? dn : _email.text.trim().split('@').first;

      // Server se asli role maloom karo
      Map<String, dynamic> info;
      try {
        info = await ApiService.syncUser(name, role: widget.role);
      } catch (e) {
        debugPrint('LOGIN: backend sync failed: $e');
        _showMsg('Server se rabta nahi hua. Dobara try karein.', error: true);
        return;
      }

      if (!mounted) return;
      final role = info['role'] as String? ?? widget.role;

      if (role == 'learner') {
        await _openLearner();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => role == 'teacher'
                ? const TeacherDashboardScreen()
                : const ParentDashboardScreen(),
          ),
              (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      //_showMsg(AuthService.errorMessage(e), error: true);
      debugPrint('LOGIN FIREBASE ERROR CODE: ${e.code}');
      debugPrint('LOGIN FIREBASE ERROR MESSAGE: ${e.message}');

      _showMsg(AuthService.errorMessage(e), error: true);
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      _showMsg('Something went wrong. PLease try again', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Learner: profile ho to MainShell, warna profile banane ka raasta.
  Future<void> _openLearner() async {
    bool hasProfile = false;
    try {
      final p = await ApiService.getProfile();
      final nick = (p['nickname'] as String?)?.trim() ?? '';
      if (nick.isNotEmpty) {
        hasProfile = true;
        LearnerProfile.current = LearnerProfile(
          nickname: nick,
          age: (p['age'] as int?) ?? 9,
          grade: (p['grade'] as String?) ?? 'Grade 4',
          avatarPath:
              (p['avatar'] as String?) ?? 'assets/pngs/avatars/avatar_1.png',
        );
        try {
          SubjectCatalog.selected = (await ApiService.getSubjects()).toSet();
        } catch (e) {
          debugPrint('LOGIN: subjects load failed: $e');
        }
      }
    } catch (e) {
      debugPrint('LOGIN: profile load failed: $e');
    }

    if (!mounted) return;

    if (hasProfile) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } else if (widget.nextBuilder != null) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: widget.nextBuilder!));
    } else {
      // Learner account hai lekin profile abhi nahi bani
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const CreateLearnerProfileScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      _showMsg(
        'Pehle email likhein, phir "Forgot password" dabayein.',
        error: true,
      );
      return;
    }
    try {
      await _auth.resetPassword(email);
      _showMsg('Password reset email bhej di gayi hai.');
    } on FirebaseAuthException catch (e) {
      _showMsg(AuthService.errorMessage(e), error: true);
    }
  }

  void _showMsg(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : AppColors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenShell(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppHeader(
              title: 'Welcome back',
              subtitle: _isLearner
                  ? 'Log in to continue your learning adventure.'
                  : 'Apne grown-up account mein login karein.',
            ),
            SizedBox(height: AppSpace.s24),
            AppTextField(
              label: 'Email',
              controller: _email,
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Email likhein' : null,
            ),
            SizedBox(height: AppSpace.s14),
            AppTextField(
              label: 'Password',
              controller: _password,
              icon: Icons.lock_outline,
              obscure: true,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Password likhein' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
                child: Text(
                  'Forgot password?',
                  style: AppText.label.c(Fg.blue),
                ),
              ),
            ),
            SizedBox(height: AppSpace.s8),
            PrimaryButton(
              label: 'Log in',
              loading: _loading,
              onPressed: _submit,
            ),
            SizedBox(height: AppSpace.s8),
            Center(
              child: TextButton(
                onPressed: _loading
                    ? null
                    : () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => SignUpScreen(
                            role: widget.role,
                            nextBuilder: widget.nextBuilder,
                          ),
                        ),
                      ),
                child: Text(
                  'New here? Create an account',
                  style: AppText.label.c(Fg.blue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
