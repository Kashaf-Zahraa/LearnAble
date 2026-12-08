import 'package:flutter/material.dart';

import '../Models/accessibility_profile.dart';
import '../Widgets/app_sizes.dart';
import '../Widgets/app_theme_controller.dart';
import '../Widgets/screen_shell.dart';
import 'accessibility_profile_detail_screen.dart';

/// Pick an accessibility profile. Tapping a card opens its detail screen,
/// where the learner can try it and then turn it on.
///
/// Open it from anywhere:
///   Navigator.push(context, MaterialPageRoute(
///       builder: (_) => const AccessibilityProfilesScreen()));
/// For onboarding use `showBack: false`.
class AccessibilityProfilesScreen extends StatelessWidget {
  final bool showBack;

  const AccessibilityProfilesScreen({super.key, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final c = AppThemeController.instance;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return ScreenShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Accessibility Profiles',
                subtitle:
                    'Choose the one that fits you best. You can change it any time.',
                showBack: showBack,
              ),
              SizedBox(height: AppSpace.s20),
              for (final profile in AccessibilityProfile.all)
                Padding(
                  padding: EdgeInsets.only(bottom: AppSpace.s12),
                  child: _ProfileCard(
                    profile: profile,
                    active: c.profile == profile.key,
                  ),
                ),
              if (c.profile != null)
                TextButton.icon(
                  onPressed: () => c.applyProfile(null),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Turn off my profile'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final AccessibilityProfile profile;
  final bool active;

  const _ProfileCard({required this.profile, required this.active});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label:
          '${profile.title}. ${profile.subtitle}'
          '${active ? ' This profile is on.' : ''}',
      child: ExcludeSemantics(
        child: Material(
          color: Fg.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(
              color: active ? Fg.btn : Fg.border,
              width: active ? 2.5 : Fg.borderWidth,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    AccessibilityProfileDetailScreen(profile: profile),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(AppSpace.s14),
              child: Row(
                children: [
                  Container(
                    width: AppSize.avatar * 0.85,
                    height: AppSize.avatar * 0.85,
                    decoration: BoxDecoration(
                      color: profile.color,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      profile.icon,
                      size: AppSize.iconXl,
                      color: const Color(0xFF14213D),
                    ),
                  ),
                  SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                profile.title,
                                style: AppText.subheading.c(Fg.ink),
                              ),
                            ),
                            if (active) ...[
                              SizedBox(width: AppSpace.s8),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppSpace.s8,
                                  vertical: AppSpace.s2,
                                ),
                                decoration: BoxDecoration(
                                  color: Fg.btn,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  'On',
                                  style: AppText.captionBold.c(Fg.onBtn),
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: AppSpace.s4),
                        Text(
                          profile.subtitle,
                          style: AppText.bodySm.c(Fg.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Fg.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
