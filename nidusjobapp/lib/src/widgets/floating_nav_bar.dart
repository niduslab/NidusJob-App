import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';

class FloatingNavBar extends ConsumerWidget {
  final int currentIndex;

  const FloatingNavBar({super.key, this.currentIndex = 0});

  static const _items = [
    (icon: Icons.home_outlined, label: 'Home', path: FeedView.routePath),
    (icon: Icons.chat_bubble_outline, label: 'Chat', path: '/chat'),
    (icon: Icons.person_outline, label: 'Profile', path: ProfileView.routePath),
    (icon: Icons.settings_outlined, label: 'Settings', path: '/settings'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(builder: (context, constraints) {
      // Scale relative to 390dp reference; floor at 75% for very narrow screens.
      final t = (constraints.maxWidth / 390).clamp(0.75, 1.0);

      final hMargin     = 40.0 * t;
      final hPadOuter   = 8.0  * t;
      final selHPad     = 16.0 * t;
      final unselHPad   = 12.0 * t;
      final iconSize    = 24.0 * t;
      final fontSize    = 14.0 * t;
      final labelLeft   = 8.0  * t;

      return Container(
      margin: EdgeInsets.only(left: hMargin, right: hMargin, bottom: 24),
      padding: EdgeInsets.symmetric(horizontal: hPadOuter, vertical: hPadOuter),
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
          final isSelected = currentIndex == index;
          return GestureDetector(
            onTap: () {
              if (currentIndex != index) context.go(item.path);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? selHPad : unselHPad,
                vertical: 10.0 * t,
              ),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.icon,
                    color: isSelected ? Colors.white : Colors.white70,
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
    );
    });
  }
}
