import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';

void main() {
  test('parses an active offer (decimal strings, plan, theme)', () {
    final o = OfferModel.fromJson({
      'slug': 'eid-50',
      'title': 'Eid special',
      'subtitle': 'Half price Professional',
      'badge_text': '50% OFF',
      'cta_text': '',
      'audience': 'job_seeker',
      'plan': {'id': 3, 'name': 'Professional Monthly', 'tier': 'professional'},
      'placements': ['top_bar'],
      'theme': 'brand_gold',
      'ends_at': '2099-01-01T00:00:00Z',
      'discount_percentage': '50.00',
      'original_price': '1000.00',
      'final_price': '500.00',
    });
    expect(o.ctaText, 'Claim offer'); // empty → default
    expect(o.planName, 'Professional Monthly');
    expect(o.saved, 500);
    expect(o.isFree, isFalse);
    expect(o.isExpired, isFalse);
    expect(o.colors.accent, const Color(0xFFE0A526));
  });

  test('free + expired offer; unknown theme falls back', () {
    final o = OfferModel.fromJson({
      'slug': 'x',
      'final_price': '0',
      'original_price': '0',
      'ends_at': '2000-01-01T00:00:00Z',
      'theme': 'neon',
    });
    expect(o.isFree, isTrue);
    expect(o.isExpired, isTrue);
    expect(o.colors.accent, OfferTheme.of('brand_forest').accent);
  });

  test('claim response maps to checkout coupon', () {
    final c = CouponResult.fromJson({
      'success': true,
      'coupon': {'id': 12, 'code': 'EID50', 'discount_percentage': '50'},
      'coupon_valid': true,
      'pricing': {
        'original_price': '1000',
        'discount_amount': '500',
        'discount_percentage': '50',
        'final_price': '500',
      },
    });
    expect(c.discountId, 12);
    expect(c.couponCode, 'EID50');
    expect(c.finalPrice, 500);
  });
}
