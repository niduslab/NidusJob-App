import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

/// The eight text styles from the design system. Headings in Satoshi,
/// everything else in Inter — the same pair as nidusjob.com. Both are bundled
/// in `assets/fonts/` (no runtime download).
///
/// Colours default to [AppColors.title] (headings, titles) and
/// [AppColors.body] (reading text); override with `.copyWith(color: …)`.
class AppText {
  const AppText._();

  static const String heading = 'Satoshi';
  static const String text = 'Inter';

  // ── Headings (Satoshi) ──────────────────────────────────────────────────
  /// 28/34 bold — ONE per screen: the page title.
  static const TextStyle display = TextStyle(
    fontFamily: heading,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.title,
  );

  /// 22/28 bold — hero names: job title on Job detail, company name.
  static const TextStyle headline = TextStyle(
    fontFamily: heading,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppColors.title,
  );

  /// 18/22 bold — section titles inside a screen, dialog titles.
  static const TextStyle title = TextStyle(
    fontFamily: heading,
    fontSize: 18,
    height: 22 / 18,
    fontWeight: FontWeight.w700,
    color: AppColors.title,
  );

  // ── Text (Inter) ────────────────────────────────────────────────────────
  /// 16/24 semibold — card titles (job, company, conversation), row titles.
  static const TextStyle subtitle = TextStyle(
    fontFamily: text,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.title,
  );

  /// 14/21 regular — running text and descriptions.
  static const TextStyle body = TextStyle(
    fontFamily: text,
    fontSize: 14,
    height: 21 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.body,
  );

  /// 13/20 medium — meta rows, chips, input labels, button labels.
  static const TextStyle label = TextStyle(
    fontFamily: text,
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w500,
    color: AppColors.body,
  );

  /// 12/19 regular — timestamps, helper text, footnotes.
  static const TextStyle caption = TextStyle(
    fontFamily: text,
    fontSize: 12,
    height: 19 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
  );

  /// 11/14 semibold — bottom-bar labels and count badges only.
  static const TextStyle micro = TextStyle(
    fontFamily: text,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.muted,
  );

  /// Material [TextTheme] built from the styles above, so plain `Text`,
  /// buttons, fields, dialogs and app bars pick them up automatically.
  static const TextTheme textTheme = TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: display,
    headlineLarge: display,
    headlineMedium: headline,
    headlineSmall: headline,
    titleLarge: title,
    titleMedium: subtitle,
    titleSmall: TextStyle(
      fontFamily: text,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
      color: AppColors.title,
    ),
    bodyLarge: TextStyle(
      fontFamily: text,
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w400,
      color: AppColors.title,
    ),
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: TextStyle(
      fontFamily: text,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: label,
    labelSmall: micro,
  );
}
