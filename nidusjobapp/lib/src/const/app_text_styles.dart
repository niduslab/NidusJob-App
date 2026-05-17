import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

class AppTextStyles {
  const AppTextStyles._();

  // ── Display / Auth ─────────────────────────────────────────────────────────
  /// 32px w900 — auth screen hero title
  static const TextStyle displayTitle = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w900,
    color: AppColors.primaryDark,
    letterSpacing: -0.5,
  );

  // ── Page / Section headings ────────────────────────────────────────────────
  /// 26px w600 — full-page titles (e.g. job detail)
  static const TextStyle heading1 = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: AppColors.black87,
  );

  /// 20px bold — in-page section headers (e.g. "My Activity")
  static const TextStyle heading2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: AppColors.black87,
  );

  /// 18px w700 — card/list section sub-headers
  static const TextStyle heading3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
    letterSpacing: -0.3,
  );

  // ── Content ────────────────────────────────────────────────────────────────
  /// 16px w600 — subtitles, card section titles
  static const TextStyle subtitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.black87,
  );

  /// 14px w600 — form labels, bold item labels
  static const TextStyle label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.black87,
  );

  /// 14px regular with line-height — body / description text
  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.grey700,
    height: 1.6,
  );

  /// 14px — secondary body, muted value text
  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    color: AppColors.grey500,
  );

  /// 13px w500 — captions, meta labels
  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.grey500,
  );

  /// 12px — small captions, timestamps, badges
  static const TextStyle captionSmall = TextStyle(
    fontSize: 12,
    color: AppColors.grey500,
  );

  // ── Interactive ────────────────────────────────────────────────────────────
  /// 14px w600 primary — tappable links and action text
  static const TextStyle link = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );
}
