import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Page title (`display`) + intro paragraph for Terms / Privacy / Refunds.
class LegalHeader extends StatelessWidget {
  final String title;
  final String intro;

  const LegalHeader({super.key, required this.title, required this.intro});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.display),
        const SizedBox(height: AppSpacing.s12),
        Text(intro, style: AppText.body),
        const SizedBox(height: AppSpacing.s24),
      ],
    );
  }
}

/// "Questions? Contact us" card.
class LegalContact extends StatelessWidget {
  const LegalContact({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      margin: const EdgeInsets.only(bottom: AppSpacing.s24),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const AppIconTile(Icons.contact_support_outlined,
              background: AppColors.surface),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Questions? Contact us',
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'info@nidusjob.com  ·  +880 1750-575661',
                  style: AppText.caption.copyWith(color: AppColors.body),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One numbered section: `title` heading, body, optional bullets + footer.
class LegalSection extends StatelessWidget {
  final String title;
  final String body;
  final List<String> bullets;
  final String? footer;

  const LegalSection({
    super.key,
    required this.title,
    required this.body,
    this.bullets = const [],
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: AppSpacing.s8),
          Text(body, style: AppText.body),
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            ...bullets.map(
              (b) => Padding(
                padding: const EdgeInsets.only(
                    bottom: AppSpacing.s4, left: AppSpacing.s4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(
                          top: 8, right: AppSpacing.s12),
                      decoration: const BoxDecoration(
                        color: AppColors.brand600,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(child: Text(b, style: AppText.body)),
                  ],
                ),
              ),
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(footer!, style: AppText.body),
          ],
        ],
      ),
    );
  }
}
