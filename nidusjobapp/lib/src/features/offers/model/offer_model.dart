import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

// Admin-managed promotional offers (web services/payment/offers.ts).
// GET /payment/offers/active/?placement=&audience=, GET /payment/offers/{slug}/,
// POST /payment/offers/{slug}/claim/.

String _s(Object? v) => v is String ? v : (v?.toString() ?? '');
double _d(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;

class OfferModel {
  final String slug;
  final String title;
  final String subtitle;
  final String badgeText;
  final String ctaText;
  final String planName;
  final String theme;
  final DateTime? endsAt;
  final double discountPercentage;
  final double originalPrice;
  final double finalPrice;
  final List<String> highlights;
  final String couponCode;
  final String supportPhone;
  final String supportEmail;

  const OfferModel({
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.ctaText,
    required this.planName,
    required this.theme,
    this.endsAt,
    required this.discountPercentage,
    required this.originalPrice,
    required this.finalPrice,
    required this.highlights,
    required this.couponCode,
    required this.supportPhone,
    required this.supportEmail,
  });

  factory OfferModel.fromJson(Map<String, dynamic> j) {
    final plan = j['plan'] is Map<String, dynamic>
        ? j['plan'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return OfferModel(
      slug: _s(j['slug']),
      title: _s(j['title']),
      subtitle: _s(j['subtitle']),
      badgeText: _s(j['badge_text']),
      ctaText: _s(j['cta_text']).isNotEmpty ? _s(j['cta_text']) : 'Claim offer',
      planName: _s(plan['name']),
      theme: _s(j['theme']),
      endsAt: DateTime.tryParse(_s(j['ends_at']))?.toLocal(),
      discountPercentage: _d(j['discount_percentage']),
      originalPrice: _d(j['original_price']),
      finalPrice: _d(j['final_price']),
      highlights: (j['highlights'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      couponCode: _s(j['coupon_code']),
      supportPhone: _s(j['support_phone']),
      supportEmail: _s(j['support_email']),
    );
  }

  bool get isFree => finalPrice <= 0;
  double get saved => (originalPrice - finalPrice).clamp(0, double.infinity);
  bool get isExpired => endsAt != null && endsAt!.isBefore(DateTime.now());
  OfferTheme get colors => OfferTheme.of(theme);
}

/// The 7 admin-selectable designs (the server sends the theme id per
/// offer), same palette as web utils/offerThemes.ts. The app draws each as
/// ONE flat colour ([solid]) — no gradient — picked so [heroText] on it is
/// ≥ 6.9:1; [hero] keeps the web's three stops for reference. Colours that
/// equal a design-system token use the token.
class OfferTheme {
  final List<Color> hero;

  /// Flat background of the offer banner / hero card.
  final Color solid;
  final Color heroText;
  final Color accent;
  final Color accentText;
  final Color highlight;
  final Color highlightText;

  const OfferTheme({
    required this.hero,
    required this.solid,
    required this.heroText,
    required this.accent,
    required this.accentText,
    required this.highlight,
    required this.highlightText,
  });

  /// Light design (dark text): gets a hairline border on light pages.
  bool get isLight => heroText.computeLuminance() < 0.5;

  static const _white = AppColors.surface;

  static const _themes = <String, OfferTheme>{
    'emerald': OfferTheme(
      hero: [Color(0xFF0B5D36), Color(0xFF138A4F), Color(0xFF05C7AE)],
      solid: Color(0xFF0B5D36),
      heroText: _white,
      // Web uses #138A4F (4.4:1 with white, below AA) — darker stop instead.
      accent: Color(0xFF0B5D36),
      accentText: _white,
      highlight: Color(0xFFFDE047),
      highlightText: Color(0xFF3B2F00),
    ),
    'slate': OfferTheme(
      hero: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF475569)],
      solid: Color(0xFF1E293B),
      heroText: _white,
      accent: Color(0xFF0F172A),
      accentText: _white,
      highlight: Color(0xFF38BDF8),
      highlightText: Color(0xFF082F49),
    ),
    'brand_forest': OfferTheme(
      hero: [Color(0xFF003023), AppColors.brand950, Color(0xFF0A655D)],
      solid: AppColors.brand950,
      heroText: _white,
      accent: AppColors.brand950,
      accentText: AppColors.mint200,
      highlight: AppColors.mint200,
      highlightText: Color(0xFF003023),
    ),
    'brand_teal': OfferTheme(
      hero: [Color(0xFF0A655D), AppColors.brand600, Color(0xFF05C7AE)],
      solid: Color(0xFF0A655D),
      heroText: _white,
      accent: AppColors.brand700,
      accentText: _white,
      highlight: AppColors.mint200,
      highlightText: Color(0xFF003023),
    ),
    'brand_mint': OfferTheme(
      hero: [Color(0xFFCDFEE4), Color(0xFFE3FBF1), Color(0xFFF6FFFB)],
      solid: Color(0xFFE3FBF1),
      heroText: AppColors.title,
      accent: AppColors.brand950,
      accentText: AppColors.mint200,
      highlight: AppColors.brand950,
      highlightText: AppColors.mint200,
    ),
    'brand_gold': OfferTheme(
      hero: [Color(0xFF003023), AppColors.brand950, AppColors.brand900],
      solid: AppColors.brand950,
      heroText: _white,
      accent: Color(0xFFE0A526),
      accentText: Color(0xFF1A1203),
      highlight: Color(0xFFF2C14E),
      highlightText: Color(0xFF1A1203),
    ),
    'brand_ocean': OfferTheme(
      hero: [AppColors.brand950, Color(0xFF0E7490), Color(0xFF1B6EC2)],
      solid: Color(0xFF0E7490),
      heroText: _white,
      accent: Color(0xFF1B6EC2),
      accentText: _white,
      highlight: AppColors.mint200,
      highlightText: Color(0xFF003023),
    ),
  };

  /// Unknown / empty theme falls back to the brand forest look.
  static OfferTheme of(String id) => _themes[id] ?? _themes['brand_forest']!;
}
