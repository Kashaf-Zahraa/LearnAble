import 'package:flutter/material.dart';

import '../Models/subject.dart';
import 'app_sizes.dart';
import 'screen_shell.dart';

/// Pehle learner ki grade ke subjects server se laata hai, phir [builder]
/// chalata hai. Load hote waqt spinner, fail hone par "Try again".
class AvailableSubjectsBuilder extends StatefulWidget {
  final WidgetBuilder builder;

  const AvailableSubjectsBuilder({super.key, required this.builder});

  @override
  State<AvailableSubjectsBuilder> createState() =>
      _AvailableSubjectsBuilderState();
}

class _AvailableSubjectsBuilderState extends State<AvailableSubjectsBuilder> {
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      await SubjectCatalog.loadAvailable();
    } catch (e) {
      debugPrint('Load available subjects failed: $e');
      _failed = true;
    }

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_failed) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Could not load your subjects.',
                textAlign: TextAlign.center,
                style: AppText.body.c(Fg.muted),
              ),
              SizedBox(height: AppSpace.s12),
              TextButton(
                onPressed: _load,
                child: Text('Try again', style: AppText.label.c(Fg.blue)),
              ),
            ],
          ),
        ),
      );
    }

    return widget.builder(context);
  }
}
