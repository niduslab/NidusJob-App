// What Nijo wears, the festival days he dresses up for, and his dance moves.
// Same rules as the web's `Assistant/nijoGear.ts`, `festival.ts` and
// `nijoDance.ts`.

/// Festival outfits (web FestivalKind).
enum FestivalKind { eid, boishakh, flag, ekushe, newyear, christmas }

class Festival {
  final FestivalKind kind;

  /// Greeting in Bangla (and English on some days).
  final String greeting;

  /// Solemn days: no party mood.
  final bool solemn;

  const Festival(this.kind, this.greeting, {this.solemn = false});
}

typedef _Fixed = ({int month, int day, int before, int after, Festival f});

const _fixed = <_Fixed>[
  (
    month: 1,
    day: 1,
    before: 0,
    after: 1,
    f: Festival(FestivalKind.newyear, 'Happy New Year! নতুন বছরের শুভেচ্ছা!'),
  ),
  (
    month: 2,
    day: 21,
    before: 0,
    after: 0,
    f: Festival(
      FestivalKind.ekushe,
      'অমর একুশে — আন্তর্জাতিক মাতৃভাষা দিবস',
      solemn: true,
    ),
  ),
  (
    month: 3,
    day: 26,
    before: 0,
    after: 0,
    f: Festival(FestivalKind.flag, 'স্বাধীনতা দিবসের শুভেচ্ছা!'),
  ),
  (
    month: 4,
    day: 14,
    before: 0,
    after: 1,
    f: Festival(FestivalKind.boishakh, 'শুভ নববর্ষ!'),
  ),
  (
    month: 12,
    day: 16,
    before: 0,
    after: 0,
    f: Festival(FestivalKind.flag, 'বিজয় দিবসের শুভেচ্ছা!'),
  ),
  (
    month: 12,
    day: 25,
    before: 0,
    after: 0,
    f: Festival(FestivalKind.christmas, 'Merry Christmas! শুভ বড়দিন!'),
  ),
];

/// Eid ul-Fitr and Eid ul-Adha (Bangladesh, best estimates; web list). The
/// outfit shows from 2 days before to 3 days after. Add later years here.
const _eidDays = [
  (2026, 3, 21),
  (2026, 5, 27),
  (2027, 3, 10),
  (2027, 5, 17),
  (2028, 2, 27),
  (2028, 5, 5),
];

/// Today's festival (local time), or null.
Festival? festivalOn([DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day, 12);
  for (final (y, m, d) in _eidDays) {
    final eid = DateTime(y, m, d, 12);
    if (!today.isBefore(eid.subtract(const Duration(days: 2))) &&
        !today.isAfter(eid.add(const Duration(days: 3)))) {
      return const Festival(FestivalKind.eid, 'ঈদ মোবারক!');
    }
  }
  for (final f in _fixed) {
    final day = DateTime(n.year, f.month, f.day, 12);
    if (!today.isBefore(day.subtract(Duration(days: f.before))) &&
        !today.isAfter(day.add(Duration(days: f.after)))) {
      return f.f;
    }
  }
  return null;
}

/// What Nijo wears: one item per journey milestone, plus today's festival
/// outfit.
class NijoGear {
  final bool star; // first application
  final bool glasses; // profile complete
  final bool verifiedPin; // verified
  final bool headset; // first interview
  final bool gradCap; // hired
  final bool scarf; // 10 applications
  final bool medal; // CV scores 80+
  final bool crown; // 3 interviews
  final FestivalKind? festival;

  const NijoGear({
    this.star = false,
    this.glasses = false,
    this.verifiedPin = false,
    this.headset = false,
    this.gradCap = false,
    this.scarf = false,
    this.medal = false,
    this.crown = false,
    this.festival,
  });

  /// Nothing extra (his usual cap and bow tie).
  static const none = NijoGear();

  bool get isEmpty =>
      !star &&
      !glasses &&
      !verifiedPin &&
      !headset &&
      !gradCap &&
      !scarf &&
      !medal &&
      !crown &&
      festival == null;

  NijoGear copyWith({
    bool? gradCap,
    FestivalKind? festival,
    bool noFestival = false,
  }) => NijoGear(
    star: star,
    glasses: glasses,
    verifiedPin: verifiedPin,
    headset: headset,
    gradCap: gradCap ?? this.gradCap,
    scarf: scarf,
    medal: medal,
    crown: crown,
    festival: noFestival ? null : festival ?? this.festival,
  );

  @override
  bool operator ==(Object other) =>
      other is NijoGear &&
      other.star == star &&
      other.glasses == glasses &&
      other.verifiedPin == verifiedPin &&
      other.headset == headset &&
      other.gradCap == gradCap &&
      other.scarf == scarf &&
      other.medal == medal &&
      other.crown == crown &&
      other.festival == festival;

  @override
  int get hashCode => Object.hash(
    star,
    glasses,
    verifiedPin,
    headset,
    gradCap,
    scarf,
    medal,
    crown,
    festival,
  );
}

/// Gear for the unlocked milestone keys (web gearFromMilestones).
NijoGear gearFromMilestones(
  Iterable<String>? unlocked, [
  FestivalKind? festival,
]) {
  final u = (unlocked ?? const <String>[]).toSet();
  return NijoGear(
    star: u.contains('first_application'),
    glasses: u.contains('profile_complete'),
    verifiedPin: u.contains('verified'),
    headset: u.contains('first_interview'),
    gradCap: u.contains('hired'),
    scarf: u.contains('ten_applications'),
    medal: u.contains('strong_cv'),
    crown: u.contains('three_interviews'),
    festival: festival,
  );
}

// ── Dance ────────────────────────────────────────────────────────────────────

/// Nijo's dance moves (web nijoDance.ts). The web dances with his whole body
/// (arms and legs); the app's Nijo is head and shoulders, so each move keeps
/// the web's body part: hops, sways, tilts and the spin.
enum DanceMove { wave, hooray, sidestep, spin, kick, disco, robot, bounce }

class DanceSpec {
  final String label;

  /// Seconds for one round (it repeats while it plays).
  final double dur;

  /// Keyframes. x / y are parts of his size; rotate in degrees.
  final List<double> x;
  final List<double> y;
  final List<double> rotate;
  final bool flip;

  const DanceSpec({
    required this.label,
    required this.dur,
    this.x = const [0, 0],
    this.y = const [0, 0],
    this.rotate = const [0, 0],
    this.flip = false,
  });
}

/// Web TEMPO: every move slowed down.
const _tempo = 2.6;

/// Web moves, body part only (`rotate` = web body rotate + head tilt).
const danceSpecs = <DanceMove, DanceSpec>{
  DanceMove.wave: DanceSpec(
    label: 'Hi there! 👋',
    dur: 1.2 * _tempo,
    rotate: [0, 9, 0, 7, 0],
  ),
  DanceMove.hooray: DanceSpec(
    label: 'Hooray!',
    dur: 1 * _tempo,
    y: [0, 0.04, -0.26, 0.04, 0],
    rotate: [0, -6, 6, 0, 0],
  ),
  DanceMove.sidestep: DanceSpec(
    label: 'Side step!',
    dur: 1.4 * _tempo,
    x: [0, -0.1, 0, 0.1, 0],
    rotate: [0, -11, 0, 11, 0],
  ),
  DanceMove.spin: DanceSpec(
    label: 'Spin!',
    dur: 0.9 * _tempo,
    y: [0, -0.08, 0],
    flip: true,
  ),
  DanceMove.kick: DanceSpec(
    label: 'Kick!',
    dur: 1.2 * _tempo,
    y: [0, -0.04, -0.04, 0, -0.04, -0.04, 0],
    rotate: [0, 6, 6, 0, -6, -6, 0],
  ),
  DanceMove.disco: DanceSpec(
    label: 'Disco time!',
    dur: 1 * _tempo,
    x: [0, -0.04, 0],
    rotate: [0, -15, 0],
  ),
  DanceMove.robot: DanceSpec(
    label: 'Beep boop 🤖',
    dur: 1.6 * _tempo,
    // Doubled frames hold each pose: sharp steps like a robot.
    rotate: [0, 12, 15, -9, -15, 0],
  ),
  DanceMove.bounce: DanceSpec(
    label: 'Bounce!',
    dur: 0.55 * _tempo,
    y: [0, 0.05, 0],
  ),
};

/// Web DANCE_ORDER.
const danceOrder = [
  DanceMove.wave,
  DanceMove.disco,
  DanceMove.kick,
  DanceMove.spin,
  DanceMove.robot,
  DanceMove.sidestep,
  DanceMove.hooray,
  DanceMove.bounce,
];
