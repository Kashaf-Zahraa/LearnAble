import 'package:flutter/material.dart';
import '../Services/api_service.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/screen_shell.dart';

/// Lets a signed-in learner redeem a one-time code shared by a parent/teacher.
class LearnerLinkScreen extends StatefulWidget {
  const LearnerLinkScreen({super.key});
  @override
  State<LearnerLinkScreen> createState() => _LearnerLinkScreenState();
}

class _LearnerLinkScreenState extends State<LearnerLinkScreen> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    final code = _controller.text.trim();
    if (code.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the full code.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await ApiService.redeemLearnerInvite(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Successfully linked with ${result['adult_role'] == 'teacher' ? 'your teacher' : 'your parent/guardian'}!',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not link account: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenShell(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppHeader(
          title: 'Connect with a grown-up',
          subtitle: 'Enter the one-time code shared by your parent or teacher.',
        ),
        SizedBox(height: AppSpace.s24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Fg.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Fg.border),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.link_rounded,
                color: Color(0xFF5367D8),
                size: 48,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                maxLength: 20,
                decoration: InputDecoration(
                  labelText: 'Link code',
                  hintText: 'Enter your code',
                  counterText: '',
                  filled: true,
                  fillColor: Fg.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _busy ? null : _redeem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Fg.btn,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Connect account'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Only share codes with someone you trust. Each code can be used once and expires after 48 hours.',
          style: AppText.caption.c(Fg.muted),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
