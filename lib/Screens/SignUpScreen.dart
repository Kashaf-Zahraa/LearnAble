import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Services/api_service.dart';
import '../Services/auth_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_widgets.dart';
import '../Widgets/screen_shell.dart';
import 'HomeScreen.dart';
import 'LoginScreen.dart';

class SignUpScreen extends StatefulWidget {
  /// 'learner', 'parent' ya 'teacher'
  final String role;

  /// Sign up ke baad kaun si screen khule. null ho to grown-up HomeScreen.
  final WidgetBuilder? nextBuilder;

  const SignUpScreen({super.key, this.role = 'parent', this.nextBuilder});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();
  bool _loading = false;

  bool get _isLearner => widget.role == 'learner';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _auth.signUp(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );

      // Backend ko role batao. Fail ho to account ban chuka hai,
      // is liye sign up ko fail nahi samajhna.
      try {
        await ApiService.syncUser(_name.text.trim(), role: widget.role);
      } catch (e) {
        debugPrint('SIGNUP: backend sync failed: $e');
        ApiService.pendingRole = widget.role;
        _showError('Account ban gaya, lekin server se rabta nahi hua.');
      }

      if (!mounted) return;
      final next = widget.nextBuilder;
      if (next != null) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: next));
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('SIGNUP ERROR: code=${e.code} message=${e.message}');
      _showError(AuthService.errorMessage(e));
    } catch (e) {
      debugPrint('SIGNUP ERROR (other): $e');
      _showError('Kuch ghalat ho gaya: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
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
              title: _isLearner
                  ? 'Create your\naccount'
                  : 'Create grown-up\naccount',
              subtitle: _isLearner
                  ? 'Sign up to save your learning adventure.'
                  : 'Ye account aap ke learner ke liye safe space banayega.',
            ),
            SizedBox(height: AppSpace.s24),
            AppTextField(
              label: _isLearner ? 'Your name' : 'Full name',
              controller: _name,
              icon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Naam likhein' : null,
            ),
            SizedBox(height: AppSpace.s14),
            AppTextField(
              label: 'Email',
              controller: _email,
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email likhein';
                final ok = RegExp(
                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                ).hasMatch(v.trim());
                return ok ? null : 'Sahi email likhein';
              },
            ),
            SizedBox(height: AppSpace.s14),
            AppTextField(
              label: 'Password',
              controller: _password,
              icon: Icons.lock_outline,
              obscure: true,
              validator: (v) => (v == null || v.length < 6)
                  ? 'Kam az kam 6 characters'
                  : null,
            ),
            SizedBox(height: AppSpace.s14),
            AppTextField(
              label: 'Confirm password',
              controller: _confirm,
              icon: Icons.lock_outline,
              obscure: true,
              validator: (v) =>
                  v != _password.text ? 'Passwords match nahi karte' : null,
            ),
            SizedBox(height: AppSpace.s24),
            PrimaryButton(
              label: 'Sign up',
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
                          builder: (_) => LoginScreen(
                            role: widget.role,
                            nextBuilder: widget.nextBuilder,
                          ),
                        ),
                      ),
                child: Text(
                  'I already have an account',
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
