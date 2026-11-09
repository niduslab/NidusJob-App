import 'package:flutter/material.dart';

/// Every colour in the app. Values match nidus-job-frontend's `theme.tsx`
/// (design system: https://claude.ai/artifact/7v6EMkvn3m1D4TRSuUdqEQ).
///
/// Use the TOKENS section in new code. The LEGACY section keeps the old names
/// working while screens are migrated; each now points at its nearest token.
/// Don't add hard-coded `Color(0x…)` in widgets — add a token here instead.
class AppColors {
  const AppColors._();

  // ══ TOKENS ══════════════════════════════════════════════════════════════

  // ── Brand (web primary) ─────────────────────────────────────────────────
  /// THE brand colour (web primary.950). Headers, primary button fill, chat
  /// button, selected tab text. White or [mint200] on it.
  static const Color brand950 = Color(0xFF004744);

  /// Pressed state of anything filled with [brand950] (web hover.primary).
  static const Color brandHover = Color(0xFF012F2D);

  /// Second dark surface stacked on [brand950].
  static const Color brand900 = Color(0xFF0E534E);

  /// Accent TEXT on light grounds: links, text buttons ("View all").
  static const Color brand700 = Color(0xFF058074);

  /// Accent MARKS only, never text: active icons, progress, focus ring,
  /// selected chip border.
  static const Color brand600 = Color(0xFF00A18F);

  /// Pressed state of [brand50] fills.
  static const Color brand100 = Color(0xFFD4FFE3);

  /// Soft selected fill: active tab pill, selected chip. Text on it: [brand950].
  static const Color brand50 = Color(0xFFEDFFF2);

  // ── Mint (web secondary) — only ON brand950 ─────────────────────────────
  /// Text and icons on [brand950] (web secondary.200). Never on light grounds.
  static const Color mint200 = Color(0xFFA8FBD3);

  /// Small highlights on [brand950]: unread dots, progress on dark.
  static const Color mint400 = Color(0xFF24E399);

  /// Success-tinted fill behind [successText].
  static const Color mint50 = Color(0xFFEAFFF5);

  // ── Text ────────────────────────────────────────────────────────────────
  /// Headings, card titles, input values (web titleText).
  static const Color title = Color(0xFF011C1B);

  /// Running text and descriptions (web bodyText).
  static const Color body = Color(0xFF505958);

  /// Secondary text, meta rows, timestamps, inactive icons (web gray.500).
  static const Color muted = Color(0xFF6A7282);

  /// Placeholders and disabled labels only (web gray.400).
  static const Color subtle = Color(0xFF99A1AF);

  // ── Surfaces & lines (web gray) ─────────────────────────────────────────
  /// Cards, sheets, inputs, dialogs, toasts.
  static const Color surface = Color(0xFFFFFFFF);

  /// Page background behind cards. The ONE off-white (web gray.50).
  static const Color canvas = Color(0xFFF9FAFB);

  /// Neutral chips, search fields, icon tiles, skeletons (web gray.100).
  static const Color sunken = Color(0xFFF3F4F6);

  /// Card edges, dividers (web gray.200).
  static const Color border = Color(0xFFE5E7EB);

  /// Input and secondary-button outlines (web gray.300).
  static const Color borderStrong = Color(0xFFD1D5DC);

  /// Hero backgrounds (Home). Brand teal at ~5% on white — same hue as
  /// [brand950], so it reads as NidusJob teal, not a second "mint" green.
  static const Color heroWash = Color(0xFFF2F6F6);

  /// Shapes inside a hero (the circle behind the orbit): teal at ~10%.
  static const Color heroWashDeep = Color(0xFFE6EFEE);

  /// Frosted bottom-bar fill, over a 20px blur.
  static const Color glass = Color(0xDBFFFFFF); // white @ 86%

  // ── Status ──────────────────────────────────────────────────────────────
  /// Success icons and fills (web success). Words use [successText].
  static const Color success = Color(0xFF00A63E);

  /// Success wording: "Applied", "Saved" (web secondary.700).
  static const Color successText = Color(0xFF008459);

  /// Warning fills (web warning). Never text on white; use [warningText].
  static const Color warning = Color(0xFFFFA500);
  static const Color warningText = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);

  /// Error icons and destructive fills (web error). Words use [errorText].
  static const Color error = Color(0xFFFB2C36);
  static const Color errorText = Color(0xFFC10007);
  static const Color errorSoft = Color(0xFFFEF2F2);

  /// Logo mark ends — splash and illustrations only, never UI.
  static const Color logoBlue = Color(0xFF0080AD);
  static const Color logoGreen = Color(0xFF30C96F);

  // ── Boosted / Premium (unchanged: the gold "boosted job" treatment) ──────
  static const Color boostedGold1 = Color(0xFFAE8625);
  static const Color boostedGold2 = Color(0xFFF7EF8A);
  static const Color boostedGold3 = Color(0xFFD2AC47);
  static const Color boostedGold4 = Color(0xFFEDC967);
  static const Color boostedText = Color(0xFF3E2A00);

  // ══ LEGACY names → tokens (migrate away screen by screen) ═══════════════
  // Old mint #2CB977 / forest #184840 palette retired 2026-11-09.

  /// → [brand600]. Was mint #2CB977 (accent icons, fills, text).
  static const Color primary = brand600;

  /// → [brand900]. Was #1E5C44 (despite the name, a DARK green).
  static const Color primaryLight = brand900;

  /// → [mint400]. Was #25D97C.
  static const Color accent = mint400;

  /// → [brand950]. Was forest #184840 (headers, dark buttons).
  static const Color primaryDark = brand950;

  /// → [brandHover]. Was #112823.
  static const Color primaryDarkest = brandHover;

  /// → [brand50]. Was mint wash #E8F7EE.
  static const Color background = brand50;

  /// → [brand50]. Was mint wash #E8F7EE.
  static const Color accentLight = brand50;

  /// → [border]. Was greenish #D1E8DC.
  static const Color cardBorder = border;

  /// Material greys → web grays.
  static const Color grey50 = canvas;
  static const Color grey100 = sunken;
  static const Color grey200 = border;
  static const Color grey300 = borderStrong;
  static const Color grey400 = subtle;
  static const Color grey500 = muted;
  static const Color grey600 = Color(0xFF4A5565); // web gray.600
  static const Color grey700 = body;

  /// → [title]. Was 87% black.
  static const Color black87 = title;

  /// → [muted]. Was 54% black.
  static const Color black54 = muted;

  /// → [muted]. Same role.
  static const Color textMuted = muted;

  /// → [title]. Was navy #1A2B4A.
  static const Color textDark = title;

  /// → [mint50]. Was #DCFCE7.
  static const Color successLight = mint50;

  /// → [errorText]. Was #DC2626.
  static const Color errorDark = errorText;

  /// → [errorSoft].
  static const Color errorSurface = errorSoft;
}
