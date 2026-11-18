import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/hired_party.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Milestone icons (web JourneyCard): what Nijo earns at each step.
const _icons = <String, IconData>{
  'first_application': Icons.star_outline_rounded,
  'profile_complete': Icons.visibility_outlined, // smart glasses
  'verified': Icons.verified_outlined,
  'first_interview': Icons.headset_mic_outlined,
  'hired': Icons.school_outlined, // graduation cap
  'ten_applications': Icons.checkroom_outlined, // shirt
  'strong_cv': Icons.military_tech_outlined, // medal
  'three_interviews': Icons.workspace_premium_outlined, // crown
};

/// What the user did, for the "Nijo levelled up" toast (web DONE_TEXT).
const _doneText = <String, String>{
  'first_application': 'You sent your first application',
  'profile_complete': 'Your profile is complete',
  'verified': "You're verified",
  'first_interview': 'You got your first interview',
  'hired': 'You got hired',
  'ten_applications': 'You sent 10 applications',
  'strong_cv': 'Your CV scores 80 or more',
  'three_interviews': 'You got 3 interviews',
};

bool _nijoOff(WidgetRef ref) {
  final access = ref.read(assistantAccessProvider).value;
  return access == null ||
      access.hidden ||
      (!access.allowed && !access.canUpgrade);
}

// ── Home card ────────────────────────────────────────────────────────────────

/// "Nijo's journey with you": eight milestones, each one something new for
/// Nijo to wear; the next one has a Go link. Hidden when Nijo is off or the
/// journey can't load.
class JourneyCard extends ConsumerWidget {
  const JourneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(assistantAccessProvider).value;
    if (access == null ||
        access.hidden ||
        (!access.allowed && !access.canUpgrade)) {
      return const SizedBox.shrink();
    }
    final journey = ref.watch(journeyProvider);
    final j = journey.value;
    if (j == null) {
      return journey.isLoading
          ? const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.s24),
              child: SkeletonBox(height: 220, radius: AppRadius.lgAll),
            )
          : const SizedBox.shrink();
    }
    if (j.milestones.isEmpty) return const SizedBox.shrink();
    final total = j.milestones.length;
    final festival = j.festivalSkins ? festivalOn() : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TapToDance(
                  mood: j.allDone ? NijoMood.celebrate : NijoMood.happy,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Nijo's journey with you", style: AppText.subtitle),
                      const SizedBox(height: 2),
                      Text(
                        '${festival == null ? '' : '${festival.greeting} '}'
                        'Each step earns Nijo something new to wear.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Row(
                        children: [
                          Expanded(child: _Progress(j.level / total)),
                          const SizedBox(width: AppSpacing.s8),
                          Text(
                            'Level ${j.level} of $total',
                            style: AppText.micro.copyWith(
                              color: AppColors.brand700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            for (var i = 0; i < j.milestones.length; i++)
              _MilestoneRow(
                m: j.milestones[i],
                isNext: j.next?.key == j.milestones[i].key,
                first: i == 0,
              ),
          ],
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final double value;
  const _Progress(this.value);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.fullAll,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 900),
        curve: Curves.easeOut,
        builder: (_, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: 6,
          backgroundColor: AppColors.sunken,
          color: AppColors.brand600,
        ),
      ),
    );
  }
}

class _MilestoneRow extends ConsumerWidget {
  final JourneyMilestone m;
  final bool isNext;
  final bool first;

  const _MilestoneRow({
    required this.m,
    required this.isNext,
    required this.first,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (bg, fg) = m.done
        ? (AppColors.brand50, AppColors.brand700)
        : isNext
        ? (AppColors.warningSoft, AppColors.warningText)
        : (AppColors.sunken, AppColors.muted);
    return Container(
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smAll),
            child: Icon(
              m.done
                  ? Icons.check_rounded
                  : _icons[m.key] ?? Icons.flag_outlined,
              size: 16,
              color: fg,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.title,
                  style: AppText.label.copyWith(
                    color: m.done || isNext ? AppColors.title : AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  m.done
                      ? 'Nijo got ${m.reward}'
                      : isNext
                      ? m.hint
                      : 'Unlocks ${m.reward}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (isNext && m.url.isNotEmpty)
            TextButton(
              onPressed: () => openAssistantLink(context, ref, m.url),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brand700,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                minimumSize: const Size(48, 36),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Go'),
                  SizedBox(width: 2),
                  Icon(Icons.arrow_forward_rounded, size: 14),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Celebrations ─────────────────────────────────────────────────────────────

/// Celebrates new milestones once (web NijoGearProvider): the full "You got
/// hired!" party for a new job, a small "Nijo levelled up" card for the rest.
/// Everything new counts as seen after the first is shown. Returns true when
/// something showed, so Home can skip its pop-ups this time.
Future<bool> maybeCelebrateJourney(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onSeeJourney,
}) async {
  try {
    await ref.read(assistantAccessProvider.future);
    if (_nijoOff(ref)) return false;
    final j = await ref.read(journeyProvider.future);
    if (j.fresh.isEmpty || !context.mounted) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;

    final pick = j.fresh.contains('hired') && j.hired != null
        ? 'hired'
        : j.fresh.last;
    unawaited(ref.read(journeyProvider.notifier).markSeen());

    if (pick == 'hired') {
      unawaited(showHiredParty(context, j.hired!));
    } else {
      showJourneyUnlock(
        context,
        keyName: pick,
        reward: j.milestone(pick)?.reward ?? 'something new',
        onSeeJourney: onSeeJourney,
      );
    }
    return true;
  } catch (_) {
    return false; // Celebrations are extra — never break Home.
  }
}

OverlayEntry? _unlockEntry;

/// Small card above the bottom bar for 9 s: "Nijo got smart glasses!".
void showJourneyUnlock(
  BuildContext context, {
  required String keyName,
  required String reward,
  VoidCallback? onSeeJourney,
}) {
  _unlockEntry?.remove();
  late final OverlayEntry entry;
  void close() {
    if (_unlockEntry == entry) _unlockEntry = null;
    if (entry.mounted) entry.remove();
  }

  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      left: AppSpacing.s16,
      right: AppSpacing.s16,
      bottom: MediaQuery.viewPaddingOf(ctx).bottom + 96,
      child: JourneyUnlockCard(
        reward: reward,
        doneText: _doneText[keyName] ?? 'New milestone',
        onClose: close,
        onSeeJourney: onSeeJourney == null
            ? null
            : () {
                close();
                onSeeJourney();
              },
      ),
    ),
  );
  _unlockEntry = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

@visibleForTesting
class JourneyUnlockCard extends StatefulWidget {
  final String reward;
  final String doneText;
  final VoidCallback onClose;
  final VoidCallback? onSeeJourney;

  const JourneyUnlockCard({
    super.key,
    required this.reward,
    required this.doneText,
    required this.onClose,
    this.onSeeJourney,
  });

  @override
  State<JourneyUnlockCard> createState() => _JourneyUnlockCardState();
}

class _JourneyUnlockCardState extends State<JourneyUnlockCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );
  Timer? _auto;

  @override
  void initState() {
    super.initState();
    _auto = Timer(const Duration(seconds: 9), _dismiss);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _in.value = 1;
    } else if (_in.isDismissed) {
      _in.forward();
    }
  }

  Future<void> _dismiss() async {
    _auto?.cancel();
    if (!mounted) return;
    if (!AppMotion.reduced(context)) await _in.reverse();
    widget.onClose();
  }

  @override
  void dispose() {
    _auto?.cancel();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _in, curve: AppMotion.enter);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.4),
          end: Offset.zero,
        ).animate(curve),
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.float,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s12,
                  AppSpacing.s4,
                  AppSpacing.s12,
                ),
                child: Row(
                  children: [
                    const NijoAvatar(size: 52, mood: NijoMood.celebrate),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'NIJO LEVELLED UP',
                            style: AppText.micro.copyWith(
                              color: AppColors.brand700,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            'Nijo got ${widget.reward}!',
                            style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text('${widget.doneText}.', style: AppText.caption),
                          if (widget.onSeeJourney != null)
                            GestureDetector(
                              onTap: widget.onSeeJourney,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  "See Nijo's journey",
                                  style: AppText.caption.copyWith(
                                    color: AppColors.brand700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss',
                      onPressed: _dismiss,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nijo on the journey card: tap him and he dances the next move for 5.6 s
/// (web useNijoDance). Nothing happens when motion is off.
class _TapToDance extends StatefulWidget {
  final NijoMood mood;
  const _TapToDance({required this.mood});

  @override
  State<_TapToDance> createState() => _TapToDanceState();
}

class _TapToDanceState extends State<_TapToDance> {
  DanceMove? _dance;
  int _next = 0;
  Timer? _stop;

  void _play() {
    if (AppMotion.reduced(context)) return;
    _stop?.cancel();
    setState(() => _dance = danceOrder[_next++ % danceOrder.length]);
    _stop = Timer(const Duration(milliseconds: 5600), () {
      if (mounted) setState(() => _dance = null);
    });
  }

  @override
  void dispose() {
    _stop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _dance == null ? null : danceSpecs[_dance]!.label;
    return Semantics(
      button: true,
      label: 'Nijo. Tap to make him dance',
      child: GestureDetector(
        onTap: _play,
        child: Tooltip(
          message: label ?? '',
          triggerMode: TooltipTriggerMode.manual,
          child: NijoAvatar(
            size: 56,
            mood: _dance == null ? widget.mood : NijoMood.happy,
            dance: _dance,
          ),
        ),
      ),
    );
  }
}
