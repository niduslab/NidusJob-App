import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/offers/model/offer_model.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

OfferModel _offer({String slug = 'launch', DateTime? endsAt}) =>
    OfferModel.fromJson({
      'slug': slug,
      'title': 'Launch offer',
      'subtitle': 'For new job seekers',
      'badge_text': 'Limited',
      'cta_text': 'Claim now',
      'plan': {'name': 'Pro'},
      'theme': 'emerald',
      'ends_at': (endsAt ?? DateTime.now().add(const Duration(days: 2)))
          .toUtc()
          .toIso8601String(),
      'discount_percentage': '50.00',
      'original_price': '1000.00',
      'final_price': '500.00',
      'coupon_code': 'NIDUS50',
      'support_phone': '+880 1700-000000',
      'support_email': 'help@example.com',
    });

/// Home stand-in: a button that runs [maybeShowOfferPopup] and records the
/// result.
class _Home extends ConsumerWidget {
  final void Function(bool) onResult;
  const _Home(this.onResult);

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async =>
            onResult(await maybeShowOfferPopup(context, ref)),
        child: const Text('open'),
      ),
    ),
  );
}

Future<List<bool>> _pumpHome(WidgetTester t, List<OfferModel> offers) async {
  final results = <bool>[];
  await t.pumpWidget(
    ProviderScope(
      overrides: [popupOffersProvider.overrideWith((_) async => offers)],
      child: MaterialApp(theme: buildAppTheme(), home: _Home(results.add)),
    ),
  );
  return results;
}

Future<void> _open(WidgetTester t) async {
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    resetOfferPopupSession();
  });

  testWidgets('shows the offer: % off, prices, code, steps, button', (t) async {
    final results = await _pumpHome(t, [_offer()]);
    await _open(t);
    expect(results, [true]);
    expect(find.text('50% OFF'), findsOneWidget);
    expect(find.text('LIMITED'), findsOneWidget);
    expect(find.text('Launch offer'), findsOneWidget);
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('৳1,000'), findsOneWidget);
    expect(find.text('৳500'), findsOneWidget);
    expect(find.text('You save ৳500'), findsOneWidget);
    expect(find.text('NIDUS50'), findsOneWidget);
    expect(find.text('1. Claim'), findsOneWidget);
    expect(find.text('Claim now'), findsOneWidget);
    expect(find.text('Need help?'), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.tap(find.text('Maybe later'));
    await t.pumpAndSettle();
    expect(find.text('50% OFF'), findsNothing);
  });

  testWidgets('copy shows Copied!', (t) async {
    await _pumpHome(t, [_offer()]);
    await _open(t);
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await t.tap(find.bySemanticsLabel('Coupon NIDUS50, copy'));
    await t.pump();
    await t.pump();
    expect(copied, 'NIDUS50');
    expect(find.text('Copied!'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('no offer, or only expired: nothing opens', (t) async {
    final results = await _pumpHome(t, [
      _offer(endsAt: DateTime.now().subtract(const Duration(minutes: 1))),
    ]);
    await _open(t);
    expect(results, [false]);
    expect(find.byType(OfferPopup), findsNothing);
  });

  testWidgets('once per session, and not again within a day', (t) async {
    final results = await _pumpHome(t, [_offer()]);
    await _open(t);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await _open(t);
    expect(results, [true, false]); // same session

    resetOfferPopupSession(); // app restart, same day
    await _open(t);
    expect(results, [true, false, false]);
  });

  testWidgets('a new offer still shows after another was seen today', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      'offer_popup_last_old': DateTime.now().millisecondsSinceEpoch,
    });
    final results = await _pumpHome(t, [
      _offer(slug: 'old'),
      _offer(slug: 'new'),
    ]);
    await _open(t);
    expect(results, [true]);
  });

  for (final width in [320.0, 412.0]) {
    testWidgets('fits a ${width}dp phone without overflow', (t) async {
      t.view.physicalSize = Size(width, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await _pumpHome(t, [_offer()]);
      await _open(t);
      expect(t.takeException(), isNull);
    });
  }
}
