import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/hired_party.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_journey.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';

final _access = AssistantAccess.fromJson({
  'allowed': true,
  'code': '',
  'message': '',
  'plan': 'Premium',
  'access_source': 'plan',
  'limit_period': 'day',
  'message_limit': 20,
  'messages_used': 3,
  'plan_messages_left': 17,
  'credits': 0,
  'messages_left': 17,
});

Map<String, dynamic> _m(
  String key,
  String title,
  String reward, {
  bool done = false,
}) => {
  'key': key,
  'title': title,
  'reward': reward,
  'hint': 'Hint for $key',
  'url': '/jobseeker/resume',
  'done': done,
  'at': done ? '2026-11-10T10:00:00Z' : null,
};

Map<String, dynamic> _journeyJson({List<String> fresh = const []}) {
  final milestones = [
    _m(
      'first_application',
      'Send your first application',
      'a star',
      done: true,
    ),
    _m(
      'profile_complete',
      'Complete your profile',
      'smart glasses',
      done: true,
    ),
    _m('strong_cv', 'Get a CV score of 80+', 'a medal'),
    _m('hired', 'Get hired', 'a graduation cap', done: fresh.contains('hired')),
  ];
  return {
    'milestones': milestones,
    'unlocked': ['first_application', 'profile_complete'],
    'new': fresh,
    'level': 2,
    'next': milestones[2],
    'hired': fresh.contains('hired')
        ? {
            'application_id': 5,
            'job_id': 9,
            'job_title': 'Flutter Developer',
            'company': 'NidusLab',
            'at': '2026-11-17T09:00:00Z',
          }
        : null,
    'festival_skins': true,
  };
}

class _Journey extends JourneyNotifier {
  final NijoJourney j;
  int seenCalls = 0;
  _Journey(this.j);
  @override
  Future<NijoJourney> build() async => j;
  @override
  Future<void> markSeen() async {
    seenCalls++;
    final cur = state.value;
    if (cur != null) state = AsyncData(cur.withoutFresh());
  }
}

/// Home stand-in: the card plus a button that runs the celebration.
class _Home extends ConsumerWidget {
  final void Function(bool) onResult;
  const _Home(this.onResult);

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextButton(
          onPressed: () async =>
              onResult(await maybeCelebrateJourney(context, ref)),
          child: const Text('celebrate'),
        ),
        const JourneyCard(),
      ],
    ),
  );
}

Future<({List<bool> results, _Journey notifier})> _pump(
  WidgetTester t, {
  List<String> fresh = const [],
  AssistantAccess? access,
}) async {
  final notifier = _Journey(NijoJourney.fromJson(_journeyJson(fresh: fresh)));
  final results = <bool>[];
  t.view.physicalSize = const Size(400, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // Animations off everywhere (dialogs too), as the phone setting does.
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        assistantAccessProvider.overrideWith((_) async => access ?? _access),
        journeyProvider.overrideWith(() => notifier),
        referralDashboardProvider.overrideWith((_) async => throw 'not needed'),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: _Home(results.add)),
    ),
  );
  await t.pumpAndSettle();
  return (results: results, notifier: notifier);
}

void main() {
  test('parses the journey', () {
    final j = NijoJourney.fromJson(_journeyJson(fresh: ['hired']));
    expect(j.milestones, hasLength(4));
    expect(j.level, 2);
    expect(j.next?.key, 'strong_cv');
    expect(j.fresh, ['hired']);
    expect(j.hired?.jobTitle, 'Flutter Developer');
    expect(j.milestone('profile_complete')?.reward, 'smart glasses');
    expect(j.withoutFresh().fresh, isEmpty);
    // Missing level → count of done steps; missing hired → null.
    final bare = NijoJourney.fromJson({
      'milestones': [_m('verified', 'Get verified', 'a badge', done: true)],
    });
    expect(bare.level, 1);
    expect(bare.hired, isNull);
    expect(bare.allDone, isTrue);
  });

  testWidgets('card: level, done / next / locked rows, Go on next only', (
    t,
  ) async {
    await _pump(t);
    expect(find.text("Nijo's journey with you"), findsOneWidget);
    expect(find.text('Level 2 of 4'), findsOneWidget);
    expect(find.text('Nijo got smart glasses'), findsOneWidget);
    expect(find.text('Hint for strong_cv'), findsOneWidget);
    expect(find.text('Unlocks a graduation cap'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
  });

  testWidgets('card hidden when Nijo is off', (t) async {
    await _pump(
      t,
      access: AssistantAccess.fromJson({'allowed': false, 'code': 'disabled'}),
    );
    expect(find.text("Nijo's journey with you"), findsNothing);
  });

  testWidgets('nothing new: no celebration', (t) async {
    final r = await _pump(t);
    await t.tap(find.text('celebrate'));
    await t.pumpAndSettle();
    expect(r.results, [false]);
    expect(r.notifier.seenCalls, 0);
  });

  testWidgets('new milestone: "Nijo levelled up" card, then gone', (t) async {
    final r = await _pump(t, fresh: ['first_application', 'profile_complete']);
    await t.tap(find.text('celebrate'));
    await t.pump();
    await t.pump();
    expect(r.results, [true]);
    expect(r.notifier.seenCalls, 1);
    // The latest one is shown; the rest count as seen.
    expect(find.text('Nijo got smart glasses!'), findsOneWidget);
    expect(find.text('Your profile is complete.'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    expect(find.byType(JourneyUnlockCard), findsNothing);
  });

  testWidgets('hired: the party, then share, then back', (t) async {
    final r = await _pump(t, fresh: ['profile_complete', 'hired']);
    await t.tap(find.text('celebrate'));
    await t.pumpAndSettle();
    expect(r.results, [true]);
    expect(find.byType(HiredParty), findsOneWidget);
    expect(find.text('You got hired!'), findsOneWidget);
    expect(find.text('Get salary tips'), findsOneWidget);
    expect(find.byType(JourneyUnlockCard), findsNothing);

    await t.tap(find.text('Share your win'));
    await t.pumpAndSettle();
    expect(find.byType(HiredShareCard), findsOneWidget);
    expect(find.text('I GOT HIRED!'), findsOneWidget);
    expect(find.text('nidusjob.com'), findsOneWidget); // no referral link
    expect(find.text('Facebook'), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.tap(find.text('Back'));
    await t.pumpAndSettle();
    await t.tap(find.text('Close').last);
    await t.pumpAndSettle();
    expect(find.byType(HiredParty), findsNothing);
  });

  testWidgets('share card uses the referral link', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          referralDashboardProvider.overrideWith(
            (_) async => ReferralDashboard.fromJson({
              'referral_link': 'https://nidusjob.com/r/ALAMIN',
            }),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ShareWin(
                hired: const JourneyHired(jobTitle: 'QA', company: 'X'),
                onBack: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('nidusjob.com/r/ALAMIN'), findsOneWidget);
  });
}
