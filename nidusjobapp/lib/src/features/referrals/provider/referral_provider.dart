import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/repository/referral_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

final referralRepositoryProvider = Provider<ReferralRepository>(
  (ref) => ReferralRepository(dio: ref.read(dioProvider)),
);

final referralDashboardProvider = FutureProvider<ReferralDashboard>((
  ref,
) async {
  final r = await ref.read(referralRepositoryProvider).dashboard();
  return r.fold((f) => throw f.message, (d) => d);
});

final referralQrProvider = FutureProvider<Uint8List>((ref) async {
  final r = await ref.read(referralRepositoryProvider).qrPng();
  return r.fold((f) => throw f.message, (b) => b);
});

class MyReferralsNotifier extends BackendPaginatedNotifier<MyReferral> {
  @override
  Future<({List<MyReferral> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    // filter = status chip (null = All).
    final r = await ref
        .read(referralRepositoryProvider)
        .referrals(page, status: filter);
    return r.fold((f) => throw f.message, (p) => p);
  }
}

final myReferralsProvider =
    NotifierProvider<MyReferralsNotifier, BackendPaginatedState<MyReferral>>(
      MyReferralsNotifier.new,
    );

class ReferralEarningsNotifier
    extends BackendPaginatedNotifier<ReferralTransaction> {
  @override
  Future<({List<ReferralTransaction> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final r = await ref.read(referralRepositoryProvider).earnings(page);
    return r.fold((f) => throw f.message, (p) => p);
  }
}

final referralEarningsProvider =
    NotifierProvider<
      ReferralEarningsNotifier,
      BackendPaginatedState<ReferralTransaction>
    >(ReferralEarningsNotifier.new);

class CashoutsNotifier extends BackendPaginatedNotifier<CashoutRequest> {
  @override
  Future<({List<CashoutRequest> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final r = await ref.read(referralRepositoryProvider).cashouts(page);
    return r.fold((f) => throw f.message, (p) => p);
  }
}

final cashoutsProvider =
    NotifierProvider<CashoutsNotifier, BackendPaginatedState<CashoutRequest>>(
      CashoutsNotifier.new,
    );

/// Money moved — reload everything that shows balance or history.
void refreshReferralData(WidgetRef ref) {
  ref.invalidate(referralDashboardProvider);
  ref.read(myReferralsProvider.notifier).refresh();
  ref.read(referralEarningsProvider.notifier).refresh();
  ref.read(cashoutsProvider.notifier).refresh();
}
