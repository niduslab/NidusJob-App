// Refer & Earn — /referrals/me/* (web services/jobseeker/referrals.ts).
// Amounts arrive as DRF decimal strings; normalise with _amt.

double _amt(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
int _int(Object? v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;
String _s(Object? v) => v is String ? v : (v?.toString() ?? '');
DateTime? _d(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
Map<String, dynamic> _m(Object? v) => v is Map<String, dynamic> ? v : const {};

String taka(double v) =>
    '৳${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

class ReferralProgram {
  final bool enabled;
  final double reward;
  final double employerReward;
  final double cSuiteReward;
  final double minCashout;
  final bool weeklyCapEnabled;
  final int weeklyCap;
  final List<String> payoutMethods;
  final int completionThreshold;
  final int employerCompletionThreshold;
  final int cSuiteCompletionThreshold;
  final String facebookPageUrl;

  const ReferralProgram({
    required this.enabled,
    required this.reward,
    required this.employerReward,
    required this.cSuiteReward,
    required this.minCashout,
    required this.weeklyCapEnabled,
    required this.weeklyCap,
    required this.payoutMethods,
    required this.completionThreshold,
    required this.employerCompletionThreshold,
    required this.cSuiteCompletionThreshold,
    required this.facebookPageUrl,
  });

  factory ReferralProgram.fromJson(Map<String, dynamic> j) => ReferralProgram(
    enabled: j['enabled'] as bool? ?? false,
    reward: _amt(j['reward_amount']),
    employerReward: _amt(j['employer_reward_amount']),
    cSuiteReward: _amt(j['c_suite_reward_amount']),
    minCashout: _amt(j['min_cashout_amount']),
    weeklyCapEnabled: j['weekly_cap_enabled'] as bool? ?? false,
    weeklyCap: _int(j['weekly_verification_cap']),
    payoutMethods: (j['payout_methods'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(),
    completionThreshold: _int(j['profile_completion_threshold']),
    employerCompletionThreshold: _int(
      j['employer_profile_completion_threshold'],
    ),
    cSuiteCompletionThreshold: _int(j['c_suite_profile_completion_threshold']),
    facebookPageUrl: _s(j['facebook_page_url']),
  );

  int thresholdFor(String userType) => switch (userType) {
    'employer' => employerCompletionThreshold,
    'c_suite' => cSuiteCompletionThreshold,
    _ => completionThreshold,
  };
}

class ReferralDashboard {
  final ReferralProgram program;
  final bool enabled;
  final String code;
  final String link;
  final int total;
  final int pending; // pending + eligible, as on web
  final int verified;
  final int rejected;
  final int verifiedThisWeek;
  final double balance;
  final double lifetimeEarned;
  final double lifetimePaidOut;
  final bool hasPendingCashout;

  /// Taps on our "share the Facebook page" buttons (not verified shares).
  final int facebookShareCount;

  const ReferralDashboard({
    required this.program,
    required this.enabled,
    required this.code,
    required this.link,
    required this.total,
    required this.pending,
    required this.verified,
    required this.rejected,
    required this.verifiedThisWeek,
    required this.balance,
    required this.lifetimeEarned,
    required this.lifetimePaidOut,
    required this.hasPendingCashout,
    this.facebookShareCount = 0,
  });

  factory ReferralDashboard.fromJson(Map<String, dynamic> j) {
    final stats = _m(j['stats']);
    final wallet = _m(j['wallet']);
    return ReferralDashboard(
      program: ReferralProgram.fromJson(_m(j['program'])),
      enabled: j['enabled'] as bool? ?? false,
      code: _s(j['code']),
      link: _s(j['referral_link']),
      total: _int(stats['total']),
      pending: _int(stats['pending']) + _int(stats['eligible']),
      verified: _int(stats['verified']),
      rejected: _int(stats['rejected']),
      verifiedThisWeek: _int(stats['verified_this_week']),
      balance: _amt(wallet['balance']),
      lifetimeEarned: _amt(wallet['lifetime_earned']),
      lifetimePaidOut: _amt(wallet['lifetime_paid_out']),
      hasPendingCashout: wallet['has_pending_cashout'] as bool? ?? false,
      facebookShareCount: _int(j['facebook_share_count']),
    );
  }

  /// Sharing needs the program on, access enabled and a code/link.
  bool get canShare => enabled && code.isNotEmpty && link.isNotEmpty;

  bool get canCashout =>
      balance >= program.minCashout && !hasPendingCashout && balance > 0;
}

class MyReferral {
  final int id;
  final String name;
  final String emailMasked;
  final String userType;
  final int profileCompleted;
  final String status; // pending | eligible | verified | rejected | revoked
  final double? reward;
  final String rejectionReason;
  final DateTime? createdAt;

  const MyReferral({
    required this.id,
    required this.name,
    required this.emailMasked,
    required this.userType,
    required this.profileCompleted,
    required this.status,
    this.reward,
    required this.rejectionReason,
    this.createdAt,
  });

  factory MyReferral.fromJson(Map<String, dynamic> j) => MyReferral(
    id: _int(j['id']),
    name: _s(j['referred_name']),
    emailMasked: _s(j['referred_email_masked']),
    userType: _s(j['referred_user_type']),
    profileCompleted: _int(j['profile_completed']),
    status: _s(j['status']),
    reward: j['reward_amount'] == null ? null : _amt(j['reward_amount']),
    rejectionReason: _s(j['rejection_reason']),
    createdAt: _d(j['created_at']),
  );

  /// Plain-language "why" — same wording as web HistoryTabs.rowHint.
  String? hint(ReferralProgram p) => switch (status) {
    'pending' =>
      userType == 'employer'
          ? 'Waiting — company profile at $profileCompleted%, needs '
                '${p.thresholdFor(userType)}% to earn'
          : 'Waiting — profile at $profileCompleted%, needs '
                '${p.thresholdFor(userType)}% to earn',
    'eligible' => 'Profile complete — reward credits within a few minutes',
    'rejected' => "Didn't pass review (fake or duplicate account) — no reward",
    'revoked' =>
      rejectionReason.isNotEmpty
          ? 'Reward taken back — $rejectionReason'
          : 'Reward taken back after review — the amount was removed '
                'from your balance',
    _ => null,
  };
}

class ReferralTransaction {
  final String type;
  final double amount;
  final double balanceAfter;
  final String description;
  final DateTime? createdAt;

  const ReferralTransaction({
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.description,
    this.createdAt,
  });

  factory ReferralTransaction.fromJson(Map<String, dynamic> j) =>
      ReferralTransaction(
        type: _s(j['transaction_type']),
        amount: _amt(j['amount']),
        balanceAfter: _amt(j['balance_after']),
        description: _s(j['description']),
        createdAt: _d(j['created_at']),
      );
}

class CashoutRequest {
  final int id;
  final double amount;
  final String method; // bkash | nagad
  final String account;
  final String status; // pending | paid | rejected | cancelled
  final String reference;
  final String rejectionReason;
  final DateTime? createdAt;

  const CashoutRequest({
    required this.id,
    required this.amount,
    required this.method,
    required this.account,
    required this.status,
    required this.reference,
    required this.rejectionReason,
    this.createdAt,
  });

  factory CashoutRequest.fromJson(Map<String, dynamic> j) => CashoutRequest(
    id: _int(j['id']),
    amount: _amt(j['amount']),
    method: _s(j['method']),
    account: _s(j['payout_account_number']),
    status: _s(j['status']),
    reference: _s(j['transaction_reference']),
    rejectionReason: _s(j['rejection_reason']),
    createdAt: _d(j['created_at']),
  );
}

String payoutMethodLabel(String m) => switch (m) {
  'bkash' => 'bKash',
  'nagad' => 'Nagad',
  _ => m,
};

/// 11-digit Bangladeshi mobile number starting with 01 (same as web).
final bdMobile = RegExp(r'^01\d{9}$');
