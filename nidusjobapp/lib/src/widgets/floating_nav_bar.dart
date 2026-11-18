import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/settings/view/settings_view.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';

class NavBarItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String path;
  const NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.path,
  });
}

const kNavBarItems = <NavBarItem>[
  NavBarItem(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: 'Home',
    path: FeedView.routePath,
  ),
  NavBarItem(
    icon: Icons.work_outline_rounded,
    activeIcon: Icons.work_rounded,
    label: 'Jobs',
    path: AllJobsView.routePath,
  ),
  NavBarItem(
    icon: Icons.business_outlined,
    activeIcon: Icons.business_rounded,
    label: 'Companies',
    path: CompaniesView.routePath,
  ),
  NavBarItem(
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
    label: 'Settings',
    path: SettingsView.routePath,
  ),
];

const _kBarHeight = 64.0;
const _kChatSize = 56.0;
const _kPillW = 56.0;
const _kPillH = 30.0;
const _kInset = 6.0;
const _kGlassBlur = 20.0;

/// Frosted-glass floating bottom bar (design system: BottomNav).
///
/// Every tab shows icon + label. The active tab gets a small `brand50` pill
/// behind its ICON only (labels like "Companies" never crowd it), a filled
/// icon and a `brand950` label. Beside the bar: a `brand950` chat button with
/// a `mint200` icon and an unread badge.
///
/// When [onTap] is provided (from the shell), taps go through it — including
/// a tap on the current tab, which the shell uses to jump back to that tab's
/// first page. Otherwise falls back to `context.go(path)`.
class FloatingNavBar extends ConsumerStatefulWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const FloatingNavBar({super.key, this.currentIndex = 0, this.onTap});

  @override
  ConsumerState<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends ConsumerState<FloatingNavBar> {
  static const _items = kNavBarItems;

  void _handleTap(int index) {
    if (index != widget.currentIndex) HapticFeedback.selectionClick();
    if (widget.onTap != null) {
      widget.onTap!(index);
    } else if (index != widget.currentIndex) {
      context.go(_items[index].path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final supportUnread = ref.watch(supportUnreadProvider);
    return LayoutBuilder(builder: (context, constraints) {
      // Phones under 400dp (most Android) get tighter margins so all four
      // labels have room; labels also scale down instead of being clipped.
      final compact = constraints.maxWidth < 400;
      final hMargin = compact ? AppSpacing.s12 : AppSpacing.s16;

      // RepaintBoundary: content scrolling underneath doesn't re-lay-out the bar.
      return RepaintBoundary(
        child: Stack(
          children: [
            // Breathing room: content fades out over the 24px above the bar
            // so it never looks jammed against the bar's top edge. Kept light
            // behind the bar so the glass still shows a hint of what's below.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.3, 1],
                      colors: [
                        AppColors.canvas.withValues(alpha: 0),
                        AppColors.canvas.withValues(alpha: 0.75),
                        AppColors.canvas.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
          // 24px fade above; small gap above the system navigation (the
          // SafeArea in the shell already clears the gesture bar).
          padding: EdgeInsets.fromLTRB(hMargin, 24, hMargin, 6),
          child: Row(
            children: [
              Expanded(
                child: _Glass(
                  child: Padding(
                    padding: const EdgeInsets.all(_kInset),
                    child: LayoutBuilder(builder: (context, c) {
                      final itemW = c.maxWidth / _items.length;
                      return Stack(
                        children: [
                          // Pill behind the active tab's icon.
                          AnimatedPositioned(
                            duration: reduced ? Duration.zero : AppMotion.base,
                            curve: AppMotion.enter,
                            left: itemW * widget.currentIndex +
                                (itemW - _kPillW) / 2,
                            top: 2,
                            width: _kPillW,
                            height: _kPillH,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.brand50,
                                borderRadius: AppRadius.fullAll,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < _items.length; i++)
                                Expanded(
                                  child: _NavItem(
                                    item: _items[i],
                                    selected: i == widget.currentIndex,
                                    // New support reply → dot on Settings
                                    // (Help & support lives there).
                                    dot: _items[i].path ==
                                            SettingsView.routePath &&
                                        supportUnread > 0,
                                    onTap: () => _handleTap(i),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              const _ChatButton(),
            ],
          ),
        ),
          ],
        ),
      );
    });
  }
}

/// Frosted white glass pill: blur, `glass` fill, bright rim, float shadow.
class _Glass extends StatelessWidget {
  final Widget child;

  const _Glass({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _kBarHeight,
      decoration: const BoxDecoration(
        borderRadius: AppRadius.fullAll,
        boxShadow: AppShadows.float,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.fullAll,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: _kGlassBlur, sigmaY: _kGlassBlur),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.glass,
              borderRadius: AppRadius.fullAll,
              border: Border.all(color: AppColors.surface.withValues(alpha: 0.9)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final NavBarItem item;
  final bool selected;
  final bool dot;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.brand950 : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: dot ? '${item.label}, new support reply' : item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // 2 + 30 icon + 2 + 16 label = 50 = bar 64 − 2×6 inset − 2 rim.
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            children: [
              SizedBox(
                height: _kPillH,
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedSwitcher(
                        duration: AppMotion.fast,
                        child: Icon(
                          selected ? item.activeIcon : item.icon,
                          key: ValueKey(selected),
                          color: color,
                          size: 24,
                        ),
                      ),
                      if (dot)
                        Positioned(
                          top: -1,
                          right: -2,
                          child: Container(
                            key: const ValueKey('nav-dot'),
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.surface, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppText.micro.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
                // Fixed 16px slot: on narrow phones or with large system
                // text the label scales down to fit (width AND height)
                // instead of being cut off or overflowing the bar.
                child: SizedBox(
                  height: 16,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(item.label, maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatButton extends ConsumerWidget {
  const _ChatButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(chatUnreadProvider);
    return Semantics(
      button: true,
      label: unread > 0 ? 'Messages, $unread unread' : 'Messages',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          FloatingChatButton.openChat(context);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: _kChatSize,
              height: _kChatSize,
              decoration: const BoxDecoration(
                color: AppColors.brand950,
                shape: BoxShape.circle,
                boxShadow: AppShadows.float,
              ),
              child: const Icon(
                Icons.chat_bubble_rounded,
                color: AppColors.mint200,
                size: 24,
              ),
            ),
            if (unread > 0)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  constraints:
                      const BoxConstraints(minWidth: 20, minHeight: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: AppRadius.fullAll,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: AppText.micro.copyWith(
                      color: AppColors.surface,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
