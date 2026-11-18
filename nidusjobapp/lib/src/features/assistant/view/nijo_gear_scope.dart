import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_gear.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';

/// What every Nijo below wears (web NijoGearContext). A [NijoAvatar] without
/// its own `gear` reads this.
class NijoGearScope extends InheritedWidget {
  final NijoGear gear;
  const NijoGearScope({super.key, required this.gear, required super.child});

  static NijoGear? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NijoGearScope>()?.gear;

  @override
  bool updateShouldNotify(NijoGearScope old) => old.gear != gear;
}

/// Puts the signed-in job seeker's gear (earned items + today's festival
/// outfit) around the whole app (web NijoGearProvider). Nothing extra while
/// logged out, while Nijo is off, or before the journey loads.
class NijoGearHost extends ConsumerWidget {
  final bool signedIn;
  final Widget child;

  const NijoGearHost({super.key, required this.signedIn, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var gear = NijoGear.none;
    if (signedIn) {
      final access = ref.watch(assistantAccessProvider).value;
      final on = access != null && !access.hidden;
      final journey = on ? ref.watch(journeyProvider).value : null;
      if (journey != null) {
        final festival = journey.festivalSkins ? festivalOn()?.kind : null;
        gear = gearFromMilestones(journey.unlocked, festival);
      }
    }
    return NijoGearScope(gear: gear, child: child);
  }
}
