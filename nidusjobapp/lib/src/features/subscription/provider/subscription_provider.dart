import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/subscription_model.dart';
import 'package:nidusjob_mobile/src/features/subscription/repository/subscription_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class SubscriptionNotifier
    extends AsyncNotifier<CurrentSubscriptionModel?> {
  late SubscriptionRepository _repo;

  @override
  Future<CurrentSubscriptionModel?> build() async {
    _repo = SubscriptionRepository(dio: ref.read(dioProvider));
    final result = await _repo.getCurrentSubscription();
    return result.fold((_) => null, (data) => data);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final result = await _repo.getCurrentSubscription();
    state = result.fold(
      (f) => AsyncError(f.message, StackTrace.current),
      (data) => AsyncData(data),
    );
  }
}

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, CurrentSubscriptionModel?>(
  SubscriptionNotifier.new,
);

class BillingHistoryNotifier extends AsyncNotifier<BillingHistoryModel?> {
  late SubscriptionRepository _repo;

  @override
  Future<BillingHistoryModel?> build() async {
    _repo = SubscriptionRepository(dio: ref.read(dioProvider));
    final result = await _repo.getBillingHistory();
    return result.fold((_) => null, (data) => data);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final result = await _repo.getBillingHistory();
    state = result.fold(
      (f) => AsyncError(f.message, StackTrace.current),
      (data) => AsyncData(data),
    );
  }
}

final billingHistoryProvider =
    AsyncNotifierProvider<BillingHistoryNotifier, BillingHistoryModel?>(
  BillingHistoryNotifier.new,
);
