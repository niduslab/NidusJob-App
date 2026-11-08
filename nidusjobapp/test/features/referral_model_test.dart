import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';

Map<String, dynamic> _dash({
  bool programOn = true,
  bool enabled = true,
  String balance = '250.00',
  bool pendingCashout = false,
}) =>
    {
      'program': {
        'enabled': programOn,
        'reward_amount': '50.00',
        'employer_reward_amount': '200.00',
        'c_suite_reward_amount': '500.00',
        'min_cashout_amount': '200.00',
        'weekly_cap_enabled': true,
        'weekly_verification_cap': 10,
        'payout_methods': ['bkash', 'nagad'],
        'profile_completion_threshold': 80,
        'employer_profile_completion_threshold': 60,
        'c_suite_profile_completion_threshold': 90,
        'facebook_page_url': '',
      },
      'eligible': true,
      'enabled': enabled,
      'code': enabled ? 'NAZ123' : null,
      'referral_link': enabled ? 'https://nidusjob.com/join?referral=NAZ123' : null,
      'stats': {'total': 7, 'pending': 2, 'eligible': 1, 'verified': 3,
                'rejected': 1, 'verified_this_week': 1},
      'wallet': {'balance': balance, 'lifetime_earned': '400.00',
                 'lifetime_paid_out': '150.00',
                 'has_pending_cashout': pendingCashout},
    };

void main() {
  test('dashboard parses decimal strings; pending includes eligible', () {
    final d = ReferralDashboard.fromJson(_dash());
    expect(d.program.reward, 50);
    expect(d.program.minCashout, 200);
    expect(d.pending, 3);
    expect(d.balance, 250);
    expect(d.canShare, isTrue);
    expect(d.canCashout, isTrue);
  });

  test('cashout blocked below minimum or with one pending', () {
    expect(ReferralDashboard.fromJson(_dash(balance: '150')).canCashout,
        isFalse);
    expect(ReferralDashboard.fromJson(_dash(pendingCashout: true)).canCashout,
        isFalse);
  });

  test('no code / link → cannot share', () {
    expect(ReferralDashboard.fromJson(_dash(enabled: false)).canShare,
        isFalse);
  });

  test('referral hints match web wording', () {
    final p = ReferralDashboard.fromJson(_dash()).program;
    MyReferral r(String status, String type, {String reason = ''}) =>
        MyReferral.fromJson({
          'id': 1,
          'status': status,
          'referred_user_type': type,
          'profile_completed': 45,
          'rejection_reason': reason,
        });
    expect(r('pending', 'job_seeker').hint(p),
        'Waiting — profile at 45%, needs 80% to earn');
    expect(r('pending', 'employer').hint(p),
        'Waiting — company profile at 45%, needs 60% to earn');
    expect(r('revoked', 'job_seeker', reason: 'Duplicate account').hint(p),
        'Reward taken back — Duplicate account');
    expect(r('verified', 'job_seeker').hint(p), isNull);
  });

  test('bKash/Nagad number rule', () {
    expect(bdMobile.hasMatch('01712345678'), isTrue);
    expect(bdMobile.hasMatch('1712345678'), isFalse);
    expect(bdMobile.hasMatch('0171234567'), isFalse);
  });
}
