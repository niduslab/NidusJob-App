import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // ── Brand ──────────────────────────────────────────────────────────────────
  static const Color primary       = Color(0xFF2CB977);
  static const Color primaryLight  = Color(0xFF1E5C44);
  static const Color accent        = Color(0xFF25D97C);
  static const Color primaryDark   = Color(0xFF184840);
  static const Color primaryDarkest= Color(0xFF112823);
  static const Color background    = Color(0xFFE8F7EE);
  static const Color accentLight   = Color(0xFFE8F7EE);
  static const Color cardBorder    = Color(0xFFD1E8DC);

  // ── Grey scale (Material grey shades) ─────────────────────────────────────
  static const Color grey50  = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);

  // ── Text ───────────────────────────────────────────────────────────────────
  static const Color black87   = Color(0xDD000000);
  static const Color black54   = Color(0x8A000000);
  static const Color textMuted = Color(0xFF6B7280); // Tailwind gray-500
  static const Color textDark  = Color(0xFF1A2B4A); // dark heading / job titles

  // ── Status ─────────────────────────────────────────────────────────────────
  static const Color success       = Color(0xFF22C55E);
  static const Color successLight  = Color(0xFFDCFCE7);
  static const Color error         = Color(0xFFEF4444);
  static const Color errorDark     = Color(0xFFDC2626);
  static const Color errorSurface  = Color(0xFFFEF2F2);

  // ── Boosted / Premium ─────────────────────────────────────────────────────
  static const Color boostedGold1  = Color(0xFFAE8625);
  static const Color boostedGold2  = Color(0xFFF7EF8A);
  static const Color boostedGold3  = Color(0xFFD2AC47);
  static const Color boostedGold4  = Color(0xFFEDC967);
  static const Color boostedText   = Color(0xFF6B4E00);
}
