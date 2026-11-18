import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/repository/offer_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

final offerRepositoryProvider = Provider<OfferRepository>(
  (ref) => OfferRepository(dio: ref.read(dioProvider)),
);

/// Active banner offers. Errors are swallowed (empty list) — a promo must
/// never break Home.
final activeOffersProvider = FutureProvider<List<OfferModel>>((ref) async {
  final result = await ref.read(offerRepositoryProvider).getActive();
  return result.fold((_) => const [], (offers) => offers);
});

/// Live offers the admin set to show as the web pop-up ("modal" placement),
/// highest priority first. Errors give an empty list.
final popupOffersProvider = FutureProvider<List<OfferModel>>((ref) async {
  final result = await ref
      .read(offerRepositoryProvider)
      .getActive(placement: 'modal');
  return result.fold((_) => const [], (offers) => offers);
});

final offerBySlugProvider = FutureProvider.autoDispose
    .family<OfferModel, String>((ref, slug) async {
  final result = await ref.read(offerRepositoryProvider).getOffer(slug);
  return result.fold((f) => throw f.message, (o) => o);
});

/// Slugs the user closed this app session (web keeps them in memory too).
class DismissedOffersNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void dismiss(String slug) => state = {...state, slug};
}

final dismissedOffersProvider =
    NotifierProvider<DismissedOffersNotifier, Set<String>>(
  DismissedOffersNotifier.new,
);
