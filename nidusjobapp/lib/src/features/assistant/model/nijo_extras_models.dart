// Nijo's chat tools (search, pins), memory, daily brief, interview day and
// mock interview. Mirrors the web's `services/jobseeker/assistant.ts`.

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

List<Map<String, dynamic>> _maps(Object? v) => v is List
    ? v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
    : const [];
List<String> _strings(Object? v) => v is List
    ? v.map((e) => '$e'.trim()).where((s) => s.isNotEmpty).toList()
    : const [];
DateTime? _date(Object? v) => DateTime.tryParse(_str(v))?.toLocal();

/// A search hit in the user's chats, or a pinned answer.
class AssistantMessageRef {
  final int messageId;
  final int conversationId;
  final String title;
  final String snippet;
  final DateTime? at;

  const AssistantMessageRef({
    required this.messageId,
    required this.conversationId,
    required this.title,
    required this.snippet,
    this.at,
  });

  factory AssistantMessageRef.fromJson(Map<String, dynamic> j) =>
      AssistantMessageRef(
        messageId: _int(j['message_id']) ?? 0,
        conversationId: _int(j['conversation_id']) ?? 0,
        title: _strOrNull(j['title']) ?? 'Chat',
        snippet: _str(j['snippet']),
        at: _date(j['at']),
      );

  static List<AssistantMessageRef> listFrom(Object? raw) =>
      _maps(raw).map(AssistantMessageRef.fromJson).toList();
}

/// Why a 👎 (one tap), same as the web.
const feedbackReasons = [
  ('wrong', 'Wrong or made up'),
  ('not_helpful', "Didn't help"),
  ('didnt_do', "Didn't do what I asked"),
  ('slow', 'Too slow'),
  ('language', 'Wrong language'),
  ('other', 'Something else'),
];

// ── Memory ─────────────────────────────────────────────────────────────────

class NijoMemory {
  final int id;

  /// preference | avoid_company
  final String kind;
  final String text;
  final String? company;

  /// chat = Nijo saved it; page = the user typed it in.
  final String source;
  final DateTime? createdAt;

  const NijoMemory({
    required this.id,
    required this.kind,
    required this.text,
    this.company,
    this.source = 'chat',
    this.createdAt,
  });

  bool get avoidCompany => kind == 'avoid_company';

  factory NijoMemory.fromJson(Map<String, dynamic> j) => NijoMemory(
        id: _int(j['id']) ?? 0,
        kind: _strOrNull(j['kind']) ?? 'preference',
        text: _str(j['text']),
        company: _strOrNull(j['company']),
        source: _strOrNull(j['source']) ?? 'chat',
        createdAt: _date(j['created_at']),
      );
}

class NijoMemories {
  /// False without Nijo, or when NidusJob switched memory off (reading and
  /// deleting still work).
  final bool available;
  final List<NijoMemory> items;
  final int max;

  const NijoMemories({this.available = true, this.items = const [], this.max = 40});

  factory NijoMemories.fromJson(Map<String, dynamic> j) => NijoMemories(
        available: j['available'] != false,
        items: _maps(j['items']).map(NijoMemory.fromJson).toList(),
        max: _int(j['max']) ?? 40,
      );
}

// ── Daily brief ────────────────────────────────────────────────────────────

class BriefState {
  /// NidusJob has the daily brief switched on.
  final bool available;

  /// The user's own switch.
  final bool enabled;

  /// Local hour it comes; null without Nijo.
  final int? hour;

  /// The newest brief Nijo sent; null if none yet.
  final BriefLatest? latest;

  const BriefState({
    this.available = false,
    this.enabled = false,
    this.hour,
    this.latest,
  });

  factory BriefState.fromJson(Map<String, dynamic> j) => BriefState(
        available: j['available'] == true,
        enabled: j['enabled'] == true,
        hour: _int(j['hour']),
        latest: BriefLatest.fromJson(j['latest']),
      );
}

/// The newest daily brief: which chat message it is, and its headline.
class BriefLatest {
  final int messageId;
  final int conversationId;

  /// Sent today (local time).
  final bool today;
  final String headline;

  const BriefLatest({
    required this.messageId,
    required this.conversationId,
    required this.today,
    required this.headline,
  });

  static BriefLatest? fromJson(Object? v) {
    if (v is! Map) return null;
    final messageId = _int(v['message_id']);
    final conversationId = _int(v['conversation_id']);
    if (messageId == null || conversationId == null) return null;
    return BriefLatest(
      messageId: messageId,
      conversationId: conversationId,
      today: v['today'] == true,
      headline: (v['headline'] as String?)?.trim() ?? '',
    );
  }
}

/// "9 AM", "12 PM".
String hourLabel(int h) => '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';

// ── Interview day + mock interview ─────────────────────────────────────────

/// Today's (or the next) interview, with what to know before it.
class InterviewDay {
  final int? invitationId;
  final String title;
  final int? jobId;
  final String? job;
  final String? company;
  final bool today;

  /// "3:00 PM" (Bangladesh time).
  final String time;
  final int? minutes;
  final String? how;
  final String? link;
  final String? location;
  final List<String> questions;

  /// When it starts, for the "Starts in 2 h 10 min" countdown.
  final DateTime? startsAt;
  final CompanyFacts? companyFacts;

  const InterviewDay({
    this.invitationId,
    required this.title,
    this.jobId,
    this.job,
    this.company,
    this.today = false,
    this.time = '',
    this.minutes,
    this.how,
    this.link,
    this.location,
    this.questions = const [],
    this.startsAt,
    this.companyFacts,
  });

  static InterviewDay? fromJson(Object? v) {
    if (v is! Map) return null;
    final j = v.cast<String, dynamic>();
    return InterviewDay(
      invitationId: _int(j['invitation_id']),
      title: _str(j['title']),
      jobId: _int(j['job_id']),
      job: _strOrNull(j['job']),
      company: _strOrNull(j['company']),
      today: j['today'] == true,
      time: _str(j['time']),
      minutes: _int(j['minutes']),
      how: _strOrNull(j['how']),
      link: _strOrNull(j['link']),
      location: _strOrNull(j['location']),
      questions: _strings(j['questions']),
      startsAt: DateTime.tryParse(_str(j['starts_at']))?.toLocal(),
      companyFacts: CompanyFacts.fromJson(j['company_facts']),
    );
  }
}

/// A few facts about the interviewing company.
class CompanyFacts {
  final String name;
  final String? industry;
  final String? size;
  final int? founded;
  final String? city;
  final String? about;

  const CompanyFacts({
    required this.name,
    this.industry,
    this.size,
    this.founded,
    this.city,
    this.about,
  });

  /// "Software · 50-200 people · Dhaka · since 2015".
  String get line => [
        ?industry,
        if (size != null) '$size people',
        ?city,
        if (founded != null) 'since $founded',
      ].join(' · ');

  bool get hasAny => line.isNotEmpty || about != null;

  static CompanyFacts? fromJson(Object? v) {
    if (v is! Map) return null;
    final name = _strOrNull(v['name']);
    if (name == null) return null;
    return CompanyFacts(
      name: name,
      industry: _strOrNull(v['industry']),
      size: _strOrNull(v['size']),
      founded: _int(v['founded']),
      city: _strOrNull(v['city']),
      about: _strOrNull(v['about']),
    );
  }
}

class PracticeSet {
  final int? jobId;
  final String? jobTitle;
  final String? company;

  /// job = questions for that job; general = everyday interview questions.
  final String source;
  final List<String> questions;

  const PracticeSet({
    this.jobId,
    this.jobTitle,
    this.company,
    this.source = 'general',
    this.questions = const [],
  });

  factory PracticeSet.fromJson(Map<String, dynamic> j) {
    final job = j['job'] is Map ? (j['job'] as Map).cast<String, dynamic>() : null;
    return PracticeSet(
      jobId: _int(job?['id']),
      jobTitle: _strOrNull(job?['title']),
      company: _strOrNull(job?['company']),
      source: _strOrNull(j['source']) ?? 'general',
      questions: _strings(j['questions']),
    );
  }
}

class AnswerScore {
  /// 0–10; null when it couldn't be rated.
  final int? score;
  final String? verdict;
  final List<String> strengths;
  final List<String> improve;
  final String? betterAnswer;

  const AnswerScore({
    this.score,
    this.verdict,
    this.strengths = const [],
    this.improve = const [],
    this.betterAnswer,
  });

  factory AnswerScore.fromJson(Map<String, dynamic> j) => AnswerScore(
        score: _int(j['score']),
        verdict: _strOrNull(j['verdict']),
        strengths: _strings(j['strengths']),
        improve: _strings(j['improve']),
        betterAnswer: _strOrNull(j['better_answer']),
      );
}

// ── Nijo's journey (web assistant/journey) ──────────────────────────────────

/// One of the eight steps (first application … hired). Each one earns Nijo
/// something to wear ([reward], e.g. "smart glasses").
class JourneyMilestone {
  final String key;
  final String title;
  final String reward;
  final String hint;

  /// Web path of the page that helps with this step (`/jobseeker/resume`).
  final String url;
  final bool done;
  final DateTime? at;

  const JourneyMilestone({
    required this.key,
    required this.title,
    required this.reward,
    required this.hint,
    required this.url,
    required this.done,
    this.at,
  });

  factory JourneyMilestone.fromJson(Map<String, dynamic> j) => JourneyMilestone(
        key: '${j['key'] ?? ''}',
        title: '${j['title'] ?? ''}',
        reward: '${j['reward'] ?? ''}',
        hint: '${j['hint'] ?? ''}',
        url: '${j['url'] ?? ''}',
        done: j['done'] == true,
        at: DateTime.tryParse('${j['at'] ?? ''}')?.toLocal(),
      );
}

/// The job the user was hired for (shown in the "You got hired!" party).
class JourneyHired {
  final int? applicationId;
  final int? jobId;
  final String jobTitle;
  final String company;

  const JourneyHired({
    this.applicationId,
    this.jobId,
    required this.jobTitle,
    required this.company,
  });

  static JourneyHired? fromJson(Object? v) {
    if (v is! Map) return null;
    final j = v.cast<String, dynamic>();
    return JourneyHired(
      applicationId: (j['application_id'] as num?)?.toInt(),
      jobId: (j['job_id'] as num?)?.toInt(),
      jobTitle: '${j['job_title'] ?? ''}',
      company: '${j['company'] ?? ''}',
    );
  }
}

class NijoJourney {
  final List<JourneyMilestone> milestones;
  final List<String> unlocked;

  /// Unlocked but not celebrated yet.
  final List<String> fresh;
  final int level;
  final JourneyMilestone? next;
  final JourneyHired? hired;
  final bool festivalSkins;

  const NijoJourney({
    required this.milestones,
    required this.unlocked,
    required this.fresh,
    required this.level,
    this.next,
    this.hired,
    this.festivalSkins = true,
  });

  factory NijoJourney.fromJson(Map<String, dynamic> j) {
    List<String> keys(Object? v) =>
        v is List ? v.map((e) => '$e').toList() : const [];
    final milestones = (j['milestones'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => JourneyMilestone.fromJson(m.cast<String, dynamic>()))
        .toList();
    final next = j['next'];
    return NijoJourney(
      milestones: milestones,
      unlocked: keys(j['unlocked']),
      fresh: keys(j['new']),
      level: (j['level'] as num?)?.toInt() ??
          milestones.where((m) => m.done).length,
      next: next is Map
          ? JourneyMilestone.fromJson(next.cast<String, dynamic>())
          : null,
      hired: JourneyHired.fromJson(j['hired']),
      festivalSkins: j['festival_skins'] != false,
    );
  }

  bool get allDone => milestones.isNotEmpty && level >= milestones.length;

  JourneyMilestone? milestone(String key) =>
      milestones.where((m) => m.key == key).firstOrNull;

  NijoJourney withoutFresh() => NijoJourney(
        milestones: milestones,
        unlocked: unlocked,
        fresh: const [],
        level: level,
        next: next,
        hired: hired,
        festivalSkins: festivalSkins,
      );
}
