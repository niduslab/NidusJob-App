import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';

/// Size of the floating Nijo button (same as the messages chat button).
const kNijoLauncherSize = 56.0;

/// Floating Nijo frog, bottom-right above the messages button on job seeker
/// pages (web: AssistantLauncher). Tap opens Nijo; with Autopilot jobs
/// waiting for answers it shows the count and opens that chat. A small moon
/// circles it while Autopilot is on. Renders nothing for users who can't use
/// Nijo at all (same rule as the Home card).
class NijoLauncher extends ConsumerWidget {
  const NijoLauncher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(assistantAccessProvider).value;
    if (access == null || access.hidden) return const SizedBox.shrink();
    if (!access.allowed && !access.canUpgrade) return const SizedBox.shrink();

    final held = access.allowed ? ref.watch(heldJobsProvider).value : null;
    final autopilotOn =
        access.allowed &&
        (ref.watch(autoApplyProvider).value?.enabled ?? false);
    final waiting = held?.count ?? 0;

    return Semantics(
      button: true,
      label: waiting > 0
          ? 'Ask Nijo, $waiting ${waiting == 1 ? 'job needs' : 'jobs need'} your answers'
          : 'Ask Nijo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => ref
            .read(routerProvider)
            .push(
              AssistantView.location(
                conversationId: waiting > 0 ? held?.conversationId : null,
              ),
            ),
        child: SizedBox.square(
          dimension: kNijoLauncherSize,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.float,
                ),
                child: NijoAvatar(size: kNijoLauncherSize, mood: NijoMood.idle),
              ),
              if (autopilotOn) const Positioned.fill(child: _Moon()),
              if (waiting > 0)
                Positioned(top: -2, right: -2, child: _Badge(count: waiting)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small mint moon circling the frog while Autopilot is on (web Satellite).
class _Moon extends StatefulWidget {
  const _Moon();

  @override
  State<_Moon> createState() => _MoonState();
}

class _MoonState extends State<_Moon> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RotationTransition(
        turns: _spin,
        child: Transform.scale(
          // Orbit just outside the frog (web: inset -7 on a 56px orb).
          scale: (kNijoLauncherSize + 14) / kNijoLauncherSize,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.mint400,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.surface, width: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: AppRadius.fullAll,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: AppText.caption.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
