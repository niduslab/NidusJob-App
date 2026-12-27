import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// "Upgrade to unlock" strip for plan-gated features: quiet `sunken` strip,
/// lock in a white tile, `brand700` "Upgrade" text button.
class LockedFeatureBanner extends StatelessWidget {
  final String title;
  final String message;

  const LockedFeatureBanner({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const AppIconTile(Icons.lock_outline_rounded,
              size: 36, background: AppColors.surface),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(message,
                    style: AppText.caption.copyWith(color: AppColors.body)),
              ],
            ),
          ),
          if (paymentsEnabled)
            TextButton(
              onPressed: () => context.push(PlansView.routePath),
              child: const Text('Upgrade'),
            ),
        ],
      ),
    );
  }
}
