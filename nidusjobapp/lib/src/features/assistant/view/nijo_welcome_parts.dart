import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_commands.dart';

// Parts of Nijo's welcome screen, from the web's `AssistantWelcome.tsx`.

/// "I can …" phrases that roll under the greeting (web CAPABILITIES).
const kNijoCapabilities = [
  'find jobs that fit you',
  'apply for you when you ask',
  'keep applying on autopilot',
  'check your CV for ATS',
  'fill the gaps in your profile',
  'track every application',
];

/// "I can `phrase`": the phrase rolls up to the next one every 2.6 s, with
/// a mint underline drawing in. Still (first phrase) when motion is off.
class CapabilitiesLine extends StatefulWidget {
  const CapabilitiesLine({super.key});

  @override
  State<CapabilitiesLine> createState() => _CapabilitiesLineState();
}

class _CapabilitiesLineState extends State<CapabilitiesLine> {
  int _i = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (reduced) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: 2600), (_) {
        if (mounted) {
          setState(() => _i = (_i + 1) % kNijoCapabilities.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppText.body.copyWith(color: AppColors.body);
    final reduced = AppMotion.reduced(context);
    return Semantics(
      label:
          'I can find jobs that fit you, apply for you when you ask, keep '
          'applying on autopilot, check your CV for ATS, fill the gaps in your '
          'profile and track every application.',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('I can ', style: style),
          Flexible(
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                switchInCurve: AppMotion.enter,
                switchOutCurve: AppMotion.enter,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                transitionBuilder: (child, a) {
                  final incoming = child.key == ValueKey(_i);
                  return SlideTransition(
                    position: Tween(
                      begin: Offset(0, incoming ? 1 : -1),
                      end: Offset.zero,
                    ).animate(a),
                    child: FadeTransition(opacity: a, child: child),
                  );
                },
                child: _Phrase(
                  key: ValueKey(_i),
                  text: kNijoCapabilities[_i],
                  style: style,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Phrase extends StatelessWidget {
  final String text;
  final TextStyle style;
  const _Phrase({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(
              color: AppColors.brand700,
              fontWeight: FontWeight.w600,
            ),
          ),
          // Underline draws in from the left.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            builder: (_, v, _) => Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: v,
                child: Container(
                  height: 2,
                  decoration: const BoxDecoration(
                    borderRadius: AppRadius.fullAll,
                    gradient: LinearGradient(
                      colors: [AppColors.mint400, AppColors.brand600],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Autopilot off" (or on · ≥N%) and "50 left today + 10 credits" (web
/// StatusChip row). The Autopilot chip opens Autopilot.
class WelcomeStatusChips extends ConsumerWidget {
  final AssistantAccess access;
  const WelcomeStatusChips({super.key, required this.access});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auto = access.autoApplyAvailable
        ? ref.watch(autoApplyProvider).value
        : null;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        if (auto != null)
          _Chip(
            onTap: () => context.push(AutopilotView.routePath),
            label: auto.enabled ? 'Autopilot, on' : 'Autopilot, off',
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: auto.enabled ? AppColors.success : AppColors.subtle,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                auto.enabled
                    ? 'Autopilot on · ≥${auto.minMatch}%'
                    : 'Autopilot off',
              ),
            ],
          ),
        _Chip(
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 13,
              color: AppColors.muted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(access.allowanceLabel ?? 'Unlimited messages'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final List<Widget> children;
  final VoidCallback? onTap;
  final String? label;
  const _Chip({required this.children, this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    final chip = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: 6,
      ),
      child: DefaultTextStyle(
        style: AppText.caption.copyWith(
          color: AppColors.body,
          fontWeight: FontWeight.w500,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
    return Semantics(
      button: onTap != null,
      label: label,
      child: Material(
        color: AppColors.surface,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? chip : InkWell(onTap: onTap, child: chip),
      ),
    );
  }
}

// ── Idea tiles ───────────────────────────────────────────────────────────────

class _Idea {
  final IconData icon;
  final String title;
  final String Function(int? minMatch) subtitle;
  final Color accent;
  const _Idea(this.icon, this.title, this.subtitle, this.accent);
}

String _fitSub(int? _) => 'Ranked by how well they fit your profile';
String _applySub(int? min) => min != null
    ? 'Every match at $min%+ in one go'
    : 'Every good match in one go';
String _autoSub(int? _) => 'Autopilot for new postings';
String _gapsSub(int? _) => 'The gaps that cost you matches';
String _appsSub(int? _) => 'Statuses, replies and next steps';
String _invSub(int? _) => "What's scheduled or waiting on you";

/// Web SUGGESTIONS, same order and accent colours.
const _ideas = [
  _Idea(
    Icons.search_rounded,
    'Find jobs that match me',
    _fitSub,
    AppColors.ideaTeal,
  ),
  _Idea(
    Icons.rocket_launch_outlined,
    'Apply to the jobs that match me',
    _applySub,
    AppColors.ideaGreen,
  ),
  _Idea(
    Icons.radar_rounded,
    'Keep applying to new matching jobs',
    _autoSub,
    AppColors.ideaCyan,
  ),
  _Idea(
    Icons.manage_accounts_outlined,
    "What's missing from my profile?",
    _gapsSub,
    AppColors.ideaPurple,
  ),
  _Idea(
    Icons.checklist_rounded,
    'How are my applications going?',
    _appsSub,
    AppColors.ideaAmber,
  ),
  _Idea(
    Icons.event_note_outlined,
    'Any interview invitations?',
    _invSub,
    AppColors.ideaBlue,
  ),
];

/// Six idea tiles: one per row on phones (web base), two from 520dp.
class IdeaTiles extends StatelessWidget {
  final int? minMatch;
  final bool disabled;
  final ValueChanged<String> onPick;

  const IdeaTiles({
    super.key,
    required this.minMatch,
    required this.disabled,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 520 ? 2 : 1;
        final w = (c.maxWidth - AppSpacing.s12 * (cols - 1)) / cols;
        return Wrap(
          spacing: AppSpacing.s12,
          runSpacing: AppSpacing.s12,
          children: [
            for (final idea in _ideas)
              SizedBox(
                width: w,
                child: _IdeaTile(
                  idea: idea,
                  subtitle: idea.subtitle(minMatch),
                  onTap: disabled ? null : () => onPick(idea.title),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _IdeaTile extends StatelessWidget {
  final _Idea idea;
  final String subtitle;
  final VoidCallback? onTap;
  const _IdeaTile({required this.idea, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.brand100),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                14,
                AppSpacing.s12,
                14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconSquare(icon: idea.icon, color: idea.accent),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          idea.title,
                          style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(subtitle, style: AppText.caption),
                      ],
                    ),
                  ),
                  Icon(Icons.north_east_rounded, size: 16, color: idea.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Coloured icon square with a soft top sheen (web tile icon).
class _IconSquare extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconSquare({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadius.mdAll,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.55],
          colors: [
            Color.alphaBlend(AppColors.surface.withValues(alpha: 0.38), color),
            color,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
            spreadRadius: -5,
          ),
        ],
      ),
      child: Icon(icon, size: 18, color: AppColors.surface),
    );
  }
}

/// "Tip: type / or press Commands…" and the "can make mistakes" note.
class WelcomeTips extends StatelessWidget {
  const WelcomeTips({super.key});

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption;
    return Column(
      children: [
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Tip: type '),
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: SlashKeycap(),
              ),
              const TextSpan(text: ' or press '),
              TextSpan(
                text: 'Commands',
                style: style.copyWith(
                  color: AppColors.brand700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const TextSpan(text: ' to see everything Nijo can do.'),
            ],
          ),
          textAlign: TextAlign.center,
          style: style.copyWith(color: AppColors.body),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Nijo is new and can make mistakes — check important details '
          'before you rely on them.',
          textAlign: TextAlign.center,
          style: AppText.micro,
        ),
      ],
    );
  }
}

/// Soft mint glow behind the welcome screen (web aurora background).
class WelcomeGlow extends StatelessWidget {
  const WelcomeGlow({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.9, -0.75),
                radius: 0.95,
                colors: [AppColors.heroMintEdge, AppColors.canvas],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1, 0.1),
                radius: 0.7,
                colors: [
                  AppColors.heroMintMid,
                  AppColors.heroMintMid.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
