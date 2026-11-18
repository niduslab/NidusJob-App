import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Red round count, "99+" above 99 (web nav badges). Hidden at 0.
class CountBadge extends StatelessWidget {
  final int count;

  const CountBadge(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.error,
        borderRadius: AppRadius.fullAll,
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: AppText.micro.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
