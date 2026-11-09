import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Bookmark toggle used on every card (jobs, companies): 40×40 hit area,
/// outlined `muted` icon → filled `brand950`, a quick scale when it flips.
class SaveIconButton extends StatelessWidget {
  final bool saved;
  final VoidCallback onTap;

  /// What is being saved, for the tooltip: "Save job", "Save company".
  final String thing;

  const SaveIconButton({
    super.key,
    required this.saved,
    required this.onTap,
    required this.thing,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: saved ? 'Saved' : 'Save $thing',
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      icon: AnimatedSwitcher(
        duration: AppMotion.fast,
        transitionBuilder: (child, a) => ScaleTransition(
            scale: Tween(begin: 0.8, end: 1.0).animate(a), child: child),
        child: Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          key: ValueKey(saved),
          size: 22,
          color: saved ? AppColors.brand950 : AppColors.muted,
        ),
      ),
    );
  }
}
