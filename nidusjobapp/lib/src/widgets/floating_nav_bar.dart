import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/settings_view.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';

class NavBarItem {
  final IconData icon;
  final String label;
  final String path;
  const NavBarItem({required this.icon, required this.label, required this.path});
}

const kNavBarItems = <NavBarItem>[
  NavBarItem(icon: Icons.home_outlined, label: 'Home', path: FeedView.routePath),
  NavBarItem(icon: Icons.work_outline_rounded, label: 'Jobs', path: AllJobsView.routePath),
  NavBarItem(icon: Icons.business_outlined, label: 'Company', path: CompaniesView.routePath),
  NavBarItem(icon: Icons.settings_outlined, label: 'Settings', path: SettingsView.routePath),
];

/// Floating pill-style bottom nav bar.
///
/// When [onTap] is provided (e.g., from the shell), taps invoke it directly so
/// the navbar state can animate without remounting. Otherwise falls back to
/// `context.go(path)`.
class FloatingNavBar extends ConsumerStatefulWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const FloatingNavBar({super.key, this.currentIndex = 0, this.onTap});

  @override
  ConsumerState<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends ConsumerState<FloatingNavBar> {
  static const _items = kNavBarItems;

  static const _animDuration = Duration(milliseconds: 320);
  static const _animCurve = Curves.easeOutCubic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(suppressGlobalChatProvider.notifier).suppress();
    });
  }

  @override
  void dispose() {
    ref.read(suppressGlobalChatProvider.notifier).show();
    super.dispose();
  }

  void _handleTap(int index) {
    if (widget.currentIndex == index) return;
    if (widget.onTap != null) {
      widget.onTap!(index);
    } else {
      context.go(_items[index].path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      // Three responsive tiers — values handpicked so the bar always fits at 320dp.
      final isTight = width < 340;
      final isCompact = width < 380;

      final hMargin   = isTight ? 8.0  : (isCompact ? 12.0 : 16.0);
      final fabGap    = isTight ? 6.0  : 8.0;
      final hPadOuter = isTight ? 6.0  : 8.0;
      final selHPad   = isTight ? 12.0 : (isCompact ? 14.0 : 16.0);
      final unselHPad = isTight ? 9.0  : (isCompact ? 11.0 : 12.0);
      final vPad      = isTight ? 8.0  : 10.0;
      final iconSize  = isTight ? 21.0 : (isCompact ? 23.0 : 24.0);
      final fontSize  = isTight ? 12.5 : (isCompact ? 13.5 : 14.0);
      final fabSize   = isTight ? 44.0 : (isCompact ? 48.0 : 52.0);

      return Padding(
        padding: EdgeInsets.only(left: hMargin, right: hMargin, bottom: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Container(
                padding: EdgeInsets.all(hPadOuter),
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
                    return _NavItem(
                      item: item,
                      isSelected: isSelected,
                      onTap: () => _handleTap(index),
                      selHPad: selHPad,
                      unselHPad: unselHPad,
                      vPad: vPad,
                      iconSize: iconSize,
                      fontSize: fontSize,
                      animDuration: _animDuration,
                      animCurve: _animCurve,
                    );
                  }),
                ),
              ),
            ),
            SizedBox(width: fabGap),
            GestureDetector(
              onTap: () => FloatingChatButton.openChat(context),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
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
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Colors.white,
                      size: isTight ? 19 : (isCompact ? 21 : 22),
                    ),
                  ),
                  Consumer(
                    builder: (_, ref, _) {
                      final unread = ref.watch(chatUnreadProvider);
                      if (unread == 0) return const SizedBox.shrink();
                      return Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 1.5),
                          ),
                          constraints: const BoxConstraints(
                              minWidth: 16, minHeight: 16),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _NavItem extends StatelessWidget {
  final NavBarItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final double selHPad;
  final double unselHPad;
  final double vPad;
  final double iconSize;
  final double fontSize;
  final Duration animDuration;
  final Curve animCurve;

  const _NavItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
    required this.selHPad,
    required this.unselHPad,
    required this.vPad,
    required this.iconSize,
    required this.fontSize,
    required this.animDuration,
    required this.animCurve,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: animDuration,
        curve: animCurve,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? selHPad : unselHPad,
          vertical: vPad,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
        ),
        child: ClipRect(
          child: AnimatedSize(
            duration: animDuration,
            curve: animCurve,
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: animDuration,
              switchInCurve: animCurve,
              switchOutCurve: animCurve,
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: isSelected
                  ? Text(
                      item.label,
                      key: ValueKey('label-${item.label}'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                    )
                  : Icon(
                      item.icon,
                      key: ValueKey('icon-${item.label}'),
                      color: Colors.white70,
                      size: iconSize,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
