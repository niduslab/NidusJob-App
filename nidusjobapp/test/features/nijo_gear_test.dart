import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_gear_scope.dart';

class _Journey extends JourneyNotifier {
  final NijoJourney j;
  _Journey(this.j);
  @override
  Future<NijoJourney> build() async => j;
}

/// Reads the gear the scope gives.
class _Probe extends StatelessWidget {
  final void Function(NijoGear?) seen;
  const _Probe(this.seen);
  @override
  Widget build(BuildContext context) {
    seen(NijoGearScope.maybeOf(context));
    return const SizedBox();
  }
}

void main() {
  group('festival days', () {
    test('fixed days, with the day after where the web adds one', () {
      expect(festivalOn(DateTime(2026, 12, 16))?.kind, FestivalKind.flag);
      expect(festivalOn(DateTime(2026, 3, 26))?.kind, FestivalKind.flag);
      expect(festivalOn(DateTime(2027, 2, 21))?.kind, FestivalKind.ekushe);
      expect(festivalOn(DateTime(2027, 2, 21))?.solemn, isTrue);
      expect(festivalOn(DateTime(2027, 4, 14))?.kind, FestivalKind.boishakh);
      expect(festivalOn(DateTime(2027, 4, 15))?.kind, FestivalKind.boishakh);
      expect(festivalOn(DateTime(2027, 4, 16)), isNull);
      expect(festivalOn(DateTime(2027, 1, 2))?.kind, FestivalKind.newyear);
      expect(
        festivalOn(DateTime(2026, 12, 25, 23, 30))?.kind,
        FestivalKind.christmas,
      );
      expect(festivalOn(DateTime(2026, 11, 18)), isNull);
    });

    test('Eid: 2 days before to 3 days after', () {
      expect(festivalOn(DateTime(2027, 3, 8))?.kind, FestivalKind.eid);
      expect(festivalOn(DateTime(2027, 3, 13))?.kind, FestivalKind.eid);
      expect(festivalOn(DateTime(2027, 3, 7)), isNull);
      expect(festivalOn(DateTime(2027, 3, 14)), isNull);
      expect(festivalOn(DateTime(2027, 3, 10))?.greeting, 'ঈদ মোবারক!');
    });
  });

  test('each milestone unlocks its item', () {
    final g = gearFromMilestones([
      'first_application',
      'profile_complete',
      'three_interviews',
      'x',
    ], FestivalKind.eid);
    expect(g.star, isTrue);
    expect(g.glasses, isTrue);
    expect(g.crown, isTrue);
    expect(
      g.gradCap || g.headset || g.medal || g.scarf || g.verifiedPin,
      isFalse,
    );
    expect(g.festival, FestivalKind.eid);
    expect(gearFromMilestones(null), NijoGear.none);
    expect(NijoGear.none.isEmpty, isTrue);
    expect(g.copyWith(gradCap: true, noFestival: true).festival, isNull);
    expect(g.copyWith(gradCap: true).gradCap, isTrue);
  });

  Future<NijoGear?> host(
    WidgetTester t, {
    required bool signedIn,
    String code = '',
  }) async {
    NijoGear? seen;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          assistantAccessProvider.overrideWith(
            (_) async => AssistantAccess.fromJson({
              'allowed': code.isEmpty,
              'code': code,
            }),
          ),
          journeyProvider.overrideWith(
            () => _Journey(
              NijoJourney.fromJson({
                'milestones': const [],
                'unlocked': ['first_application', 'verified'],
                'festival_skins': false,
              }),
            ),
          ),
        ],
        child: NijoGearHost(signedIn: signedIn, child: _Probe((g) => seen = g)),
      ),
    );
    await t.pumpAndSettle();
    return seen;
  }

  testWidgets('app scope: the user\'s gear when signed in', (t) async {
    final g = await host(t, signedIn: true);
    expect(g?.star, isTrue);
    expect(g?.verifiedPin, isTrue);
    expect(g?.festival, isNull); // festival_skins off
  });

  testWidgets('app scope: nothing when logged out or Nijo is off', (t) async {
    expect(await host(t, signedIn: false), NijoGear.none);
    expect(await host(t, signedIn: true, code: 'disabled'), NijoGear.none);
  });

  testWidgets('every dance move plays without errors, in all gear', (t) async {
    for (final move in DanceMove.values) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: NijoAvatar(
              size: 80,
              mood: NijoMood.celebrate,
              dance: move,
              gear: const NijoGear(
                star: true,
                glasses: true,
                verifiedPin: true,
                headset: true,
                gradCap: true,
                scarf: true,
                medal: true,
                crown: true,
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(t.takeException(), isNull, reason: move.name);
    }
    for (final k in FestivalKind.values) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: NijoAvatar(size: 80, gear: NijoGear(festival: k)),
          ),
        ),
      );
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull, reason: k.name);
    }
    await t.pumpWidget(const SizedBox());
  });
}
