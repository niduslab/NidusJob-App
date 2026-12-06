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

  /// Home hero wash (web Home hero gradient): [heroMintEdge] at the sides,
  /// [heroMintMid] between, [heroMintCenter] in the middle.
  static const Color heroMintEdge = Color(0xFFD7F5E5);
  static const Color heroMintMid = Color(0xFFEBF9F2);
  static const Color heroMintCenter = Color(0xFFF5FDF8);

  /// Thin wave lines and pulsing dots on the Home hero (web #B7EACF / #8EDBB0).
  static const Color heroWave = Color(0xFFB7EACF);
  static const Color heroDot = Color(0xFF8EDBB0);

  /// "AI Handle It." in the Home hero headline only (web green.600). Not a
  /// brand colour: buttons, links and tabs stay teal.
  static const Color heroHeadline = Color(0xFF16A34A);

  /// Nijo idea tiles (web AssistantWelcome accents): one colour per idea
  /// icon square. Only on Nijo's welcome screen.
  static const Color ideaTeal = Color(0xFF0F766E);
  static const Color ideaGreen = Color(0xFF047857);
  static const Color ideaCyan = Color(0xFF0E7490);
  static const Color ideaPurple = Color(0xFF6D28D9);
  static const Color ideaAmber = Color(0xFFB45309);
  static const Color ideaBlue = Color(0xFF0369A1);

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

  // ── AI search glow (web Hero search border) ───────────────────────────────
  // The moving green ↔ orange border of the Home search bar. Only there:
  // nowhere else in the app, so it keeps meaning "AI search".
  static const Color aiGlowGreen = Color(0xFF4EE19C);
  static const Color aiGlowOrange = Color(0xFFF69335);
  static const Color aiIconLight = Color(0xFF93FDA8);
  static const Color aiIconDark = Color(0xFF139048);

  // Resume template swatches (AI resume picker) — each template's accent,
  // same as the web's TEMPLATE_ACCENT.
  static const Color resumeMinimal = Color(0xFF111827);
  static const Color resumeModern = Color(0xFF1F4D7A);
  static const Color resumeExecutive = Color(0xFF4A4038);
  static const Color resumeCreative = Color(0xFF5A2A55);
  static const Color resumeClassic = Color(0xFF111111);
  static const Color resumeFinance = Color(0xFF6B2733);
  static const Color resumeSales = Color(0xFF14233A);
  static const Color resumeMarketing = Color(0xFF0F766E);
  static const Color resumeGovernment = Color(0xFF1F2937);
  static const Color resumeFederal = Color(0xFF111111);
  static const Color resumeSoftware = Color(0xFF0F2A44);
  static const Color resumeDataScience = Color(0xFF0E7490);
  static const Color resumeProduct = Color(0xFF4338CA);
  static const Color resumeUiUx = Color(0xFFDB2777);
}
