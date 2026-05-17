import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';

class FloatingNavBar extends ConsumerStatefulWidget {
  final int currentIndex;
  const FloatingNavBar({super.key, this.currentIndex = 0});

  @override
  ConsumerState<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends ConsumerState<FloatingNavBar> {
  static const _items = [
    (icon: Icons.home_outlined, label: 'Home', path: FeedView.routePath),
    (icon: Icons.work_outline_rounded, label: 'Jobs', path: RecommendedJobsView.routePath),
    (icon: Icons.person_outline, label: 'Profile', path: ProfileView.routePath),
    (icon: Icons.settings_outlined, label: 'Settings', path: '/settings'),
  ];

  @override
  void initState() {
    super.initState();
    // Suppress the global overlay — this navbar provides the chat FAB itself.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(suppressGlobalChatProvider.notifier).suppress();
    });
  }

  @override
  void dispose() {
    ref.read(suppressGlobalChatProvider.notifier).show();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // Scale relative to 390dp reference; floor at 75% for very narrow screens.
      final t = (constraints.maxWidth / 390).clamp(0.75, 1.0);

      final hMargin    = 40.0 * t;
      final hPadOuter  = 8.0  * t;
      final selHPad    = 16.0 * t;
      final unselHPad  = 12.0 * t;
      final iconSize   = 24.0 * t;
      final fontSize   = 14.0 * t;
      final labelLeft  = 8.0  * t;
      const fabSize    = 52.0;

      return Container(
        margin: EdgeInsets.only(left: hMargin, right: hMargin, bottom: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── Nav bar pill ──────────────────────────────────────────
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: hPadOuter, vertical: hPadOuter),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_items.length, (index) {
                    final item = _items[index];
                    final isSelected = widget.currentIndex == index;
                    return GestureDetector(
                      onTap: () {
                        if (widget.currentIndex != index) {
                          context.go(item.path);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSelected ? selHPad : unselHPad,
                          vertical: 10.0 * t,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.icon,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white70,
                              size: iconSize,
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              child: SizedBox(
                                width: isSelected ? null : 0,
                                child: Padding(
                                  padding: EdgeInsets.only(left: labelLeft),
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: fontSize,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            // ── Gap = hMargin (equal to left margin and right margin) ─
            SizedBox(width: hMargin),
            // ── Chat FAB ──────────────────────────────────────────────
            GestureDetector(
              onTap: () => FloatingChatButton.openChat(context),
              child: Container(
                width: fabSize,
                height: fabSize,
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
