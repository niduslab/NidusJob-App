// Models derived from:
// GET /payment/subscription/current/
// GET /payment/history/
// GET /payment/subscription/history/

class SubscriptionPlanInfo {
  final String tier;
  final String billingCycle;
  final String tierDisplay;
  final String billingCycleDisplay;
  final int jobLimit;
  final double finalPrice;
  final List<String> features;

  const SubscriptionPlanInfo({
    required this.tier,
    required this.billingCycle,
    required this.tierDisplay,
    required this.billingCycleDisplay,
    required this.jobLimit,
    required this.finalPrice,
    required this.features,
  });

  factory SubscriptionPlanInfo.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'] as List<dynamic>? ?? [];
    final features = rawFeatures.map((f) {
      if (f is String) return f;
      if (f is Map<String, dynamic>) return f['name'] as String? ?? '';
      return '';
    }).where((s) => s.isNotEmpty).toList();
    return SubscriptionPlanInfo(
      tier: json['tier'] as String? ?? '',
      billingCycle: json['billing_cycle'] as String? ?? '',
      tierDisplay: json['tier_display'] as String? ?? '',
      billingCycleDisplay: json['billing_cycle_display'] as String? ?? '',
      jobLimit: (json['job_limit'] as int?) ?? 0,
      finalPrice: double.tryParse(json['final_price']?.toString() ?? '') ?? 0.0,
      features: features,
    );
  }
}

class ActiveSubscriptionModel {
  final int id;
  final SubscriptionPlanInfo plan;
  final String statusDisplay;
  final bool isActive;
  final bool isInGracePeriod;
  final DateTime startDate;
  final DateTime endDate;
  final int remainingDays;
  final int jobsRemaining;
  final int jobsUsed;
  final String amountPaid;

  const ActiveSubscriptionModel({
    required this.id,
    required this.plan,
    required this.statusDisplay,
    required this.isActive,
    required this.isInGracePeriod,
    required this.startDate,
    required this.endDate,
    required this.remainingDays,
    required this.jobsRemaining,
    required this.jobsUsed,
    required this.amountPaid,
  });

  factory ActiveSubscriptionModel.fromJson(Map<String, dynamic> json) =>
      ActiveSubscriptionModel(
        id: (json['id'] as int?) ?? 0,
        plan: SubscriptionPlanInfo.fromJson(
            json['plan'] as Map<String, dynamic>? ?? {}),
        statusDisplay: json['status_display'] as String? ?? '',
        isActive: json['is_active'] as bool? ?? false,
        isInGracePeriod: json['is_in_grace_period'] as bool? ?? false,
        startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
            DateTime.now(),
        endDate: DateTime.tryParse(json['end_date'] as String? ?? '') ??
            DateTime.now(),
        remainingDays: (json['remaining_days'] as int?) ?? 0,
        jobsRemaining: (json['jobs_remaining'] as int?) ?? 0,
        jobsUsed: (json['jobs_used'] as int?) ?? 0,
        amountPaid: json['amount_paid'] as String? ?? '0.00',
      );
}

class UserCreditsModel {
  final int availableCredits;
  final int skillGapAnalysis;
  final int interviewQuestionCredits;
  final int externalJobSaveCredits;
  final int directMessageCredits;
  final int applicationBoostCredits;
  final int jobBoostCredits;

  const UserCreditsModel({
    required this.availableCredits,
    required this.skillGapAnalysis,
    required this.interviewQuestionCredits,
    required this.externalJobSaveCredits,
    required this.directMessageCredits,
    required this.applicationBoostCredits,
    required this.jobBoostCredits,
  });

  factory UserCreditsModel.fromJson(Map<String, dynamic> json) =>
      UserCreditsModel(
        availableCredits: (json['available_credits'] as int?) ?? 0,
        skillGapAnalysis: (json['skill_gap_analysis'] as int?) ?? 0,
        interviewQuestionCredits:
            (json['interview_question_generation_credits'] as int?) ?? 0,
        externalJobSaveCredits:
            (json['external_job_save_credits'] as int?) ?? 0,
        directMessageCredits: (json['direct_message_credits'] as int?) ?? 0,
        applicationBoostCredits:
            (json['application_boost_credits'] as int?) ?? 0,
        jobBoostCredits: (json['job_boost_credits'] as int?) ?? 0,
      );
}

class CurrentSubscriptionModel {
  final ActiveSubscriptionModel? subscription;
  final UserCreditsModel credits;

  const CurrentSubscriptionModel({
    required this.subscription,
    required this.credits,
  });

  factory CurrentSubscriptionModel.fromJson(Map<String, dynamic> json) {
    final subJson = json['subscription'] as Map<String, dynamic>?;
    final creditsJson =
        json['credits'] as Map<String, dynamic>? ?? {};
    return CurrentSubscriptionModel(
      subscription:
          subJson != null ? ActiveSubscriptionModel.fromJson(subJson) : null,
      credits: UserCreditsModel.fromJson(creditsJson),
    );
  }
}

// ── Plans (GET /payment/subscription/plans/?user_type=job_seeker) ─────────────

class SubscriptionPlan {
  final int id;
  final String tier;
  final String name;
  final String description;
  final double basePrice;
  final double discountPercentage;
  final double finalPrice;
  final int aiCredits;
  final List<String> features;
  final String billingCycle;
  final int durationDays;

  const SubscriptionPlan({
    required this.id,
    required this.tier,
    required this.name,
    required this.description,
    required this.basePrice,
    required this.discountPercentage,
    required this.finalPrice,
    required this.aiCredits,
    required this.features,
    required this.billingCycle,
    required this.durationDays,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'] as List<dynamic>? ?? [];
    final features = rawFeatures.map((f) {
      if (f is String) return f;
      if (f is Map<String, dynamic>) return f['name'] as String? ?? '';
      return '';
    }).where((s) => s.isNotEmpty).toList();
    return SubscriptionPlan(
      id: (json['id'] as int?) ?? 0,
      tier: json['tier'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      basePrice: double.tryParse(json['base_price']?.toString() ?? '') ?? 0.0,
      discountPercentage: double.tryParse(json['discount_percentage']?.toString() ?? '') ?? 0.0,
      finalPrice: double.tryParse(json['final_price']?.toString() ?? '') ?? 0.0,
      aiCredits: (json['ai_credits'] as int?) ?? 0,
      features: features,
      billingCycle: json['billing_cycle'] as String? ?? 'monthly',
      durationDays: (json['duration_days'] as int?) ?? 30,
    );
  }

  bool get isFree => finalPrice == 0;
  bool get isMonthly => billingCycle == 'monthly';
  bool get isYearly => billingCycle == 'yearly';
  bool get isQuarterly => billingCycle == 'quarterly';
}

// ── Credit Packages (GET /payment/subscription/credit-packages/?user_type=job_seeker) ─

class CreditPackage {
  final int id;
  final int credits;
  final int bonusCredits;
  final int totalCredits;
  final double finalPrice;
  final String creditType;

  const CreditPackage({
    required this.id,
    required this.credits,
    required this.bonusCredits,
    required this.totalCredits,
    required this.finalPrice,
    required this.creditType,
  });

  factory CreditPackage.fromJson(Map<String, dynamic> json) => CreditPackage(
        id: (json['id'] as int?) ?? 0,
        credits: (json['credits'] as int?) ?? 0,
        bonusCredits: (json['bonus_credits'] as int?) ?? 0,
        totalCredits: (json['total_credits'] as int?) ?? 0,
        finalPrice: double.tryParse(json['final_price']?.toString() ?? '') ?? 0.0,
        creditType: json['credit_type'] as String? ?? '',
      );
}

// ── Per-Job Plans (GET /payment/subscription/per-job-plans/) ──────────────────

class PerJobPlan {
  final int id;
  final String name;
  final String description;
  final double finalPrice;
  final int jobLimit;
  final int durationDays;
  final List<String> features;

  const PerJobPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.finalPrice,
    required this.jobLimit,
    required this.durationDays,
    required this.features,
  });

  factory PerJobPlan.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'] as List<dynamic>? ?? [];
    final features = rawFeatures.map((f) {
      if (f is String) return f;
      if (f is Map<String, dynamic>) return f['name'] as String? ?? '';
      return '';
    }).where((s) => s.isNotEmpty).toList();
    return PerJobPlan(
      id: (json['id'] as int?) ?? 0,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      finalPrice: double.tryParse(json['final_price']?.toString() ?? '') ?? 0.0,
      jobLimit: (json['job_limit'] as int?) ?? 1,
      durationDays: (json['duration_days'] as int?) ?? 30,
      features: features,
    );
  }
}

// ── Coupon Result (POST /payment/coupon/apply/) ────────────────────────────────

class CouponResult {
  final String couponCode;
  final double originalPrice;
  final double discountPercentage;
  final double finalPrice;

  const CouponResult({
    required this.couponCode,
    required this.originalPrice,
    required this.discountPercentage,
    required this.finalPrice,
  });

  factory CouponResult.fromJson(Map<String, dynamic> json) {
    final pricing = json['pricing'] as Map<String, dynamic>? ?? {};
    return CouponResult(
      couponCode: json['coupon_code'] as String? ?? '',
      originalPrice:
          double.tryParse(pricing['original_price']?.toString() ?? '') ?? 0,
      discountPercentage:
          double.tryParse(pricing['discount_percentage']?.toString() ?? '') ?? 0,
      finalPrice:
          double.tryParse(pricing['final_price']?.toString() ?? '') ?? 0,
    );
  }
}

// ── Billing History ──────────────────────────────────────────────────────────

class PaymentRecordModel {
  final int id;
  final String tranId;
  final String amount;
  final String status;
  final String paymentPurpose;
  final String? cardIssuer;
  final String? tranDate;
  final DateTime createdAt;

  const PaymentRecordModel({
    required this.id,
    required this.tranId,
    required this.amount,
    required this.status,
    required this.paymentPurpose,
    this.cardIssuer,
    this.tranDate,
    required this.createdAt,
  });

  factory PaymentRecordModel.fromJson(Map<String, dynamic> json) =>
      PaymentRecordModel(
        id: (json['id'] as int?) ?? 0,
        tranId: json['tran_id'] as String? ?? '',
        amount: json['amount'] as String? ?? '0.00',
        status: json['status'] as String? ?? '',
        paymentPurpose: json['payment_purpose'] as String? ?? '',
        cardIssuer: json['card_issuer'] as String?,
        tranDate: json['tran_date'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

class SubscriptionTransactionModel {
  final int id;
  final String transactionTypeDisplay;
  final String? fromPlanDisplay;
  final String toPlanDisplay;
  final String amount;
  final String prorationCredit;
  final DateTime createdAt;

  const SubscriptionTransactionModel({
    required this.id,
    required this.transactionTypeDisplay,
    this.fromPlanDisplay,
    required this.toPlanDisplay,
    required this.amount,
    required this.prorationCredit,
    required this.createdAt,
  });

  factory SubscriptionTransactionModel.fromJson(Map<String, dynamic> json) {
    final fromPlan = json['from_plan'] as Map<String, dynamic>?;
    final toPlan = json['to_plan'] as Map<String, dynamic>? ?? {};
    return SubscriptionTransactionModel(
      id: (json['id'] as int?) ?? 0,
      transactionTypeDisplay: json['transaction_type_display'] as String? ?? '',
      fromPlanDisplay: fromPlan?['tier_display'] as String?,
      toPlanDisplay: toPlan['tier_display'] as String? ?? '',
      amount: json['amount'] as String? ?? '0.00',
      prorationCredit: json['proration_credit'] as String? ?? '0.00',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class BillingHistoryModel {
  final List<PaymentRecordModel> payments;
  final List<SubscriptionTransactionModel> transactions;

  const BillingHistoryModel({
    required this.payments,
    required this.transactions,
  });
}
