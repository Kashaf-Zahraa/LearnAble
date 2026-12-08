import 'package:flutter/material.dart';

import '../Services/narration_service.dart';
import 'app_sizes.dart';
import 'screen_shell.dart';

class BoardPhrase {
  final IconData icon;
  final String text;
  const BoardPhrase(this.icon, this.text);
}

/// Tap-to-talk board for learners who do not speak.
/// Tapping a button shows the phrase in large text and says it aloud
/// (even if Text Narration is off). Use it on any screen: `const CommunicationBoard()`.
class CommunicationBoard extends StatefulWidget {
  final List<BoardPhrase> phrases;

  const CommunicationBoard({super.key, this.phrases = defaultPhrases});

  static const defaultPhrases = <BoardPhrase>[
    BoardPhrase(Icons.check_circle_rounded, 'Yes'),
    BoardPhrase(Icons.cancel_rounded, 'No'),
    BoardPhrase(Icons.front_hand_rounded, 'I need help'),
    BoardPhrase(Icons.replay_rounded, 'Please repeat'),
    BoardPhrase(Icons.pause_circle_rounded, 'I need a break'),
    BoardPhrase(Icons.restaurant_rounded, 'I am hungry'),
    BoardPhrase(Icons.task_alt_rounded, 'I am done'),
    BoardPhrase(Icons.favorite_rounded, 'Thank you'),
  ];

  @override
  State<CommunicationBoard> createState() => _CommunicationBoardState();
}

class _CommunicationBoardState extends State<CommunicationBoard> {
  String? _said;

  void _say(String text) {
    setState(() => _said = text);
    Narrator.instance.say(text, force: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Fg.tintAdaptive,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          alignment: Alignment.center,
          child: Text(
            _said ?? 'Tap a button to speak',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _said == null ? Fg.muted : Fg.ink,
              fontSize: _said == null ? 14 : 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(height: AppSpace.s10),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = AppSpace.s10;
            final w = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final phrase in widget.phrases)
                  SizedBox(
                    width: w,
                    child: Material(
                      color: Fg.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        side: BorderSide(
                          color: Fg.border,
                          width: Fg.borderWidth,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        onTap: () => _say(phrase.text),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpace.s10,
                            vertical: AppSpace.s14,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                phrase.icon,
                                size: AppSize.iconXl,
                                color: Fg.btn,
                              ),
                              SizedBox(height: AppSpace.s6),
                              Text(
                                phrase.text,
                                textAlign: TextAlign.center,
                                style: AppText.label.c(Fg.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
