import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';

/// Why a plan feature can or can't be used. Mirrors the web's Messages gate.
enum PlanAccessReason {
  /// Allowed, or subscription not loaded yet — the backend still enforces
  /// the quota on every request, so the UI never blocks while unsure.
  allowed,
  noSubscription,
  notInPlan,
  limitReached,
}

class PlanAccess {
  final PlanAccessReason reason;

  /// Uses left this billing cycle; null = unlimited or unknown.
  final int? remaining;

  const PlanAccess(this.reason, {this.remaining});

  bool get allowed => reason == PlanAccessReason.allowed;

  String get title => switch (reason) {
        PlanAccessReason.noSubscription => 'Subscription required',
        PlanAccessReason.notInPlan => 'Not included in your plan',
        PlanAccessReason.limitReached => 'Limit reached',
        PlanAccessReason.allowed => '',
      };
}

/// Feature codes from `feature_usage.features`.
abstract final class PlanFeature {
  static const directMessage = 'direct_message';
}

/// Access to an on/off plan flag (e.g. `anti_ghosting_tracker_enabled`).
/// Like [planAccess], never blocks while [data] is unknown — the backend
/// still answers 403 if the plan lacks the feature.
PlanAccess planFlagAccess(
  CurrentSubscriptionModel? data,
  bool Function(SubscriptionPlanInfo plan) flag,
) {
  if (data == null) return const PlanAccess(PlanAccessReason.allowed);
  final plan = data.subscription?.plan;
  if (plan == null) return const PlanAccess(PlanAccessReason.noSubscription);
  return flag(plan)
      ? const PlanAccess(PlanAccessReason.allowed)
      : const PlanAccess(PlanAccessReason.notInPlan);
}

/// Access to a quota feature (e.g. [PlanFeature.directMessage]) for a job
/// seeker. [data] is the value of `subscriptionProvider` (null = unknown).
PlanAccess planAccess(CurrentSubscriptionModel? data, String feature) {
  if (data == null) return const PlanAccess(PlanAccessReason.allowed);
  if (data.subscription == null) {
    return const PlanAccess(PlanAccessReason.noSubscription);
  }
  final usage = data.featureUsage;
  // Old backend without feature_usage: don't block.
  if (usage == null) return const PlanAccess(PlanAccessReason.allowed);

  final f = usage[feature];
  // Entry missing → this job-seeker plan doesn't include the feature.
  if (f == null || !f.enabled || f.cycleLimit == 0) {
    return const PlanAccess(PlanAccessReason.notInPlan);
  }
  if (f.isUnlimited) return const PlanAccess(PlanAccessReason.allowed);
  final remaining = f.remaining!;
  return remaining <= 0
      ? const PlanAccess(PlanAccessReason.limitReached, remaining: 0)
      : PlanAccess(PlanAccessReason.allowed, remaining: remaining);
}
