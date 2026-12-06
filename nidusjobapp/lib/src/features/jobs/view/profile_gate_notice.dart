import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/apply_requirement.dart';

/// "Your profile is 62% complete — you need at least 80% to apply", with a
/// bar marking the minimum and the first few missing fields. Shown above the
/// apply button while the profile is below the admin-set minimum.
class ProfileGateNotice extends StatelessWidget {
  final ApplyRequirement requirement;
  const ProfileGateNotice({super.key, required this.requirement});

  @override
  Widget build(BuildContext context) {
    final have = requirement.profilePercent.clamp(0, 100);
    final need = requirement.minimumPercent.clamp(0, 100);
    final missing = requirement.missingFields;
    final shown = missing.take(3).map((f) => f.label).join(', ');
    final more = missing.length - missing.take(3).length;
    final text = AppText.caption.copyWith(color: AppColors.warningText);

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 18, color: AppColors.warningText),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your profile is $have% complete',
                          style: AppText.label.copyWith(
                              color: AppColors.warningText,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('You need at least $need% to apply for jobs.',
                          style: text),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            // Progress, with a tick where the minimum sits.
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, c) => SizedBox(
                  height: 12,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Container(
                        height: 6,
                        width: c.maxWidth * have / 100,
                        decoration: BoxDecoration(
                          color: AppColors.warning,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Positioned(
                        left: (c.maxWidth * need / 100 - 1)
                            .clamp(0, c.maxWidth - 2),
                        child: Container(
                          width: 2,
                          height: 12,
                          color: AppColors.warningText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (shown.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Still missing: $shown${more > 0 ? ' +$more more' : ''}',
                style: text,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
