import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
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

// ── Palette: neutral glass + ONE accent (brand green) ────────────────────────
const _kActive = Color(0xFF1E9E63); // brand green, one step deeper for text
const _kInactive = Color(0xFF6B7280);
final _kPill = AppColors.primary.withValues(alpha: 0.14);
const _kGlassBlur = 18.0;
// Gentle overshoot so the pill "lands" instead of stopping dead.
const _kSlide = Cubic(0.34, 1.25, 0.64, 1);
const _kSlideTime = Duration(milliseconds: 420);

/// Frosted-glass floating bottom nav: blurred white bar, every tab shows icon +
/// label, a soft green pill slides to the selected tab, matching glass chat
/// button on the right.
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
    return LayoutBuilder(builder: (context, constraints) {
      // Two tiers so the bar always fits at 320dp.
      final compact = constraints.maxWidth < 360;
      final hMargin = compact ? 10.0 : 16.0;
      final barHeight = compact ? 62.0 : 66.0;
      final iconSize = compact ? 21.0 : 23.0;
      final labelSize = compact ? 10.0 : 11.0;
      const inset = 6.0;

      // RepaintBoundary: scrolling content repaints without re-running the
      // bar's layout; only the blur samples what's behind it.
      return RepaintBoundary(
        child: Padding(
          padding: EdgeInsets.fromLTRB(hMargin, 0, hMargin, 14),
          child: Row(
            children: [
              Expanded(
                child: _Glass(
                  height: barHeight,
                  radius: barHeight / 2,
                  child: Padding(
                    padding: const EdgeInsets.all(inset),
                    child: LayoutBuilder(builder: (context, c) {
                      final itemW = c.maxWidth / _items.length;
                      return Stack(
                        children: [
                          // Sliding pill behind the selected tab.
                          AnimatedPositioned(
                            duration: _kSlideTime,
                            curve: _kSlide,
                            left: itemW * widget.currentIndex,
                            top: 0,
                            bottom: 0,
                            width: itemW,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _kPill,
                                borderRadius: BorderRadius.circular(
                                    (barHeight - inset * 2) / 2),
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
                                    iconSize: iconSize,
                                    labelSize: labelSize,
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
              SizedBox(width: compact ? 8 : 10),
              _ChatButton(size: barHeight),
            ],
          ),
        ),
      );
    });
  }
}

/// Frosted white glass: soft shadow, blur, translucent fill, bright rim.
class _Glass extends StatelessWidget {
  final double height;
  final double radius;
  final bool circle;
  final Widget child;

  const _Glass({
    required this.height,
    required this.radius,
    required this.child,
  }) : circle = false;

  const _Glass.circle({required double size, required this.child})
      : height = size,
        radius = size / 2,
        circle = true;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      height: height,
      width: circle ? height : null,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: _kGlassBlur, sigmaY: _kGlassBlur),
          child: Container(
            alignment: circle ? Alignment.center : null,
            decoration: BoxDecoration(
              // Slightly brighter at the top = light catching the glass.
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.82),
                  Colors.white.withValues(alpha: 0.68),
                ],
              ),
              borderRadius: borderRadius,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.9),
                width: 1,
              ),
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
  final double iconSize;
  final double labelSize;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.selected,
    required this.iconSize,
    required this.labelSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _kActive : _kInactive;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: color),
              duration: const Duration(milliseconds: 220),
              builder: (_, c, _) => Icon(
                selected ? item.activeIcon : item.icon,
                color: c,
                size: iconSize,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              // Start from the theme so the app font (Plus Jakarta Sans) is
              // kept — a bare TextStyle here would drop the font family.
              style: (Theme.of(context).textTheme.labelSmall ??
                      const TextStyle())
                  .copyWith(
                color: color,
                fontSize: labelSize,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.1,
                height: 1.1,
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatButton extends ConsumerWidget {
  final double size;

  const _ChatButton({required this.size});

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
            _Glass.circle(
              size: size,
              child: Icon(
                Icons.chat_bubble_rounded,
                color: _kActive,
                size: size * 0.38,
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
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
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
