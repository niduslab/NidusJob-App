import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';

const _sub = {
  'id': 1,
  'plan': {'id': 1, 'tier': 'standard'},
  'is_active': true,
};

CurrentSubscriptionModel _data({
  Object? subscription = _sub,
  Map<String, dynamic>? features,
  bool withUsage = true,
}) =>
    CurrentSubscriptionModel.fromJson({
      'subscription': subscription,
      'credits': <String, dynamic>{},
      if (withUsage)
        'feature_usage': {
          'period_start': '2026-11-01',
          'features': features ?? <String, dynamic>{},
        },
    });

Map<String, dynamic> _dm({
  Object limit = 50,
  Object remaining = 10,
  bool? enabled,
}) =>
    {
      'direct_message': {
        'label': 'Direct messages',
        'cycle_limit': limit,
        'remaining_this_cycle': remaining,
        'used_this_cycle': 40,
        'enabled': ?enabled,
      },
    };

PlanAccessReason _reason(CurrentSubscriptionModel? d) =>
    planAccess(d, PlanFeature.directMessage).reason;

void main() {
  test('unknown data never blocks', () {
    expect(_reason(null), PlanAccessReason.allowed);
  });

  test('no subscription', () {
    expect(_reason(_data(subscription: null)), PlanAccessReason.noSubscription);
  });

  test('backend without feature_usage does not block', () {
    expect(_reason(_data(withUsage: false)), PlanAccessReason.allowed);
  });

  test('feature missing from plan = not in plan', () {
    expect(_reason(_data()), PlanAccessReason.notInPlan);
  });

  test('disabled or zero limit = not in plan', () {
    expect(_reason(_data(features: _dm(enabled: false))),
        PlanAccessReason.notInPlan);
    expect(_reason(_data(features: _dm(limit: 0))), PlanAccessReason.notInPlan);
  });

  test('remaining counts down, zero = limit reached', () {
    final a = planAccess(_data(features: _dm()), PlanFeature.directMessage);
    expect(a.allowed, isTrue);
    expect(a.remaining, 10);
    expect(_reason(_data(features: _dm(remaining: 0))),
        PlanAccessReason.limitReached);
  });

  test("'unlimited' and -1 mean unlimited", () {
    final a = planAccess(
        _data(features: _dm(limit: 'unlimited', remaining: 'unlimited')),
        PlanFeature.directMessage);
    expect(a.allowed, isTrue);
    expect(a.remaining, isNull);
    expect(_reason(_data(features: _dm(limit: -1, remaining: -1))),
        PlanAccessReason.allowed);
  });
}
