// Nijo's Autopilot (auto-apply), the jobs it holds for screening answers,
// and Nijo's activity log. Mirrors the web's `services/jobseeker/assistant.ts`
// (AutoApplyCardData, AutoApplyState, HeldJob, AssistantAction…). Lenient
// parsing: a newer backend may add fields.

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

bool _bool(Object? v) => v == true;
List<Map<String, dynamic>> _maps(Object? v) => v is List
    ? v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
    : const [];
List<String> _strings(Object? v) => v is List
    ? v.map((e) => '$e'.trim()).where((s) => s.isNotEmpty).toList()
    : const [];
DateTime? _date(Object? v) => DateTime.tryParse(_str(v))?.toLocal();

/// One thing autopilot did with a job.
class AutoApplyDecision {
  final int? jobId;
  final String title;
  final String company;

  /// applied | skipped | failed
  final String status;

  /// Skip reason (same codes as apply results), '' otherwise.
  final String reason;
  final String detail;
  final int? match;
  final int? applicationId;

  /// chat | rule
  final String source;
  final DateTime? at;
  final String url;

  const AutoApplyDecision({
    this.jobId,
    required this.title,
    required this.company,
    required this.status,
    this.reason = '',
    this.detail = '',
    this.match,
    this.applicationId,
    this.source = 'rule',
    this.at,
    this.url = '',
  });

  factory AutoApplyDecision.fromJson(Map<String, dynamic> j) => AutoApplyDecision(
        jobId: _int(j['job_id']),
        title: _str(j['title']),
        company: _str(j['company']),
        status: _str(j['status']),
        reason: _str(j['reason']),
        detail: _str(j['detail']),
        match: _int(j['match']),
        applicationId: _int(j['application_id']),
        source: _strOrNull(j['source']) ?? 'rule',
        at: _date(j['at']),
        url: _str(j['url']),
      );
}

/// The standing auto-apply rule (`GET /assistant/auto-apply/`, the
/// `auto_apply` card, and the preview on the "turn on?" card).
class AutoApplyData {
  final bool enabled;

  /// NidusJob has auto-apply switched on.
  final bool available;
  final int minMatch;
  final bool withCoverLetter;

  /// Name of the CV it sends; null = no CV uploaded. [hasCv] = the field was
  /// sent at all (older payloads leave the CV section out).
  final String? cv;
  final bool hasCv;
  final bool cvFollowsPrimary;

  /// A different CV for certain kinds of jobs (first match wins).
  /// [resumeId] is null from older servers.
  final List<({List<String> titles, String cv, int? resumeId})> cvRoutes;

  /// Job focus: titles (matched by meaning) and/or categories. Both empty =
  /// any job above the minimum match. [hasFocus] = the fields were sent.
  final List<String> titles;
  final List<({String slug, String name})> categories;
  final bool hasFocus;

  /// Applications per day right now; 0 / null = no limit.
  final int? dailyLimit;
  final int appliedToday;
  final String pausedReason;

  /// The user's own per-day number; null = NidusJob's maximum.
  final int? ownDailyLimit;

  /// NidusJob's ceiling per day (0 = none); null = older server (no pace).
  final int? maxDailyLimit;

  /// Switches itself off then; null = runs until stopped.
  final DateTime? activeUntil;
  final int? planApplicationsLeft;

  /// Paused for today until then (null = not paused).
  final DateTime? snoozedUntil;
  final DateTime? lastRunAt;
  final List<AutoApplyDecision> recent;

  /// The last 7 days, oldest first (today last); empty from older servers.
  final List<AutoApplyDay> week;

  const AutoApplyData({
    this.enabled = false,
    this.available = true,
    this.minMatch = 70,
    this.withCoverLetter = false,
    this.cv,
    this.hasCv = false,
    this.cvFollowsPrimary = true,
    this.cvRoutes = const [],
    this.titles = const [],
    this.categories = const [],
    this.hasFocus = false,
    this.dailyLimit,
    this.appliedToday = 0,
    this.pausedReason = '',
    this.ownDailyLimit,
    this.maxDailyLimit,
    this.activeUntil,
    this.planApplicationsLeft,
    this.snoozedUntil,
    this.lastRunAt,
    this.recent = const [],
    this.week = const [],
  });

  /// Every kind of job it applies to, as shown.
  List<String> get focus => [...titles, for (final c in categories) c.name];

  factory AutoApplyData.fromJson(Map<String, dynamic> j) => AutoApplyData(
        enabled: _bool(j['enabled']),
        available: j['available'] != false,
        minMatch: _int(j['min_match']) ?? 70,
        withCoverLetter: _bool(j['with_cover_letter']),
        cv: _strOrNull(j['cv']),
        hasCv: j.containsKey('cv'),
        cvFollowsPrimary: j['cv_follows_primary'] != false,
        cvRoutes: [
          for (final r in _maps(j['cv_routes']))
            if (_str(r['cv']).isNotEmpty)
              (
                titles: _strings(r['titles']),
                cv: _str(r['cv']),
                resumeId: _int(r['resume_id']),
              ),
        ],
        titles: _strings(j['titles']),
        categories: [
          for (final c in _maps(j['categories']))
            (slug: _str(c['slug']), name: _strOrNull(c['name']) ?? _str(c['slug'])),
        ],
        hasFocus: j.containsKey('titles') || j.containsKey('categories'),
        dailyLimit: _int(j['daily_limit']),
        appliedToday: _int(j['applied_today']) ?? 0,
        pausedReason: _str(j['paused_reason']),
        ownDailyLimit: _int(j['own_daily_limit']),
        maxDailyLimit: _int(j['max_daily_limit']),
        activeUntil: _date(j['active_until']),
        planApplicationsLeft: _int(j['plan_applications_left']),
        snoozedUntil: _date(j['snoozed_until']),
        lastRunAt: _date(j['last_run_at']),
        recent: _maps(j['recent']).map(AutoApplyDecision.fromJson).toList(),
        week: _maps(j['week']).map(AutoApplyDay.fromJson).toList(),
      );
}

/// What autopilot sent on one day (web: AutoApplyDay).
class AutoApplyDay {
  /// The local day, "2026-12-07".
  final String date;

  /// "Mon".
  final String weekday;
  final int count;

  /// What was sent (may be fewer than [count]); `status` is empty here.
  final List<AutoApplyDecision> jobs;

  const AutoApplyDay({
    required this.date,
    required this.weekday,
    required this.count,
    this.jobs = const [],
  });

  DateTime? get day => DateTime.tryParse(date);

  factory AutoApplyDay.fromJson(Map<String, dynamic> j) => AutoApplyDay(
        date: _str(j['date']),
        weekday: _str(j['weekday']),
        count: _int(j['count']) ?? 0,
        jobs: _maps(j['jobs']).map(AutoApplyDecision.fromJson).toList(),
      );
}

/// What the "turn on autopilot?" card's own editors can offer.
class AutopilotOptions {
  final List<({int id, String name, bool primary})> cvs;

  /// Job titles from the user's profile (current role, past roles).
  final List<String> suggestedTitles;

  /// NidusJob's daily maximum; 0 = none.
  final int maxDailyLimit;

  const AutopilotOptions({
    this.cvs = const [],
    this.suggestedTitles = const [],
    this.maxDailyLimit = 0,
  });

  static AutopilotOptions? fromJson(Object? v) {
    if (v is! Map) return null;
    final j = v.cast<String, dynamic>();
    return AutopilotOptions(
      cvs: [
        for (final c in _maps(j['cvs']))
          if (_int(c['id']) != null)
            (id: _int(c['id'])!, name: _str(c['name']), primary: _bool(c['primary'])),
      ],
      suggestedTitles: _strings(j['suggested_titles']),
      maxDailyLimit: _int(j['max_daily_limit']) ?? 0,
    );
  }
}

/// The "turn on autopilot?" proposal: every setting it would use.
class AutopilotProposal {
  final String summary;
  final AutoApplyData preview;

  /// Things worth a look before turning it on ("No CV uploaded yet").
  final List<String> checks;
  final AutopilotOptions? options;

  const AutopilotProposal({
    required this.summary,
    required this.preview,
    this.checks = const [],
    this.options,
  });

  factory AutopilotProposal.fromJson(Map<String, dynamic> j) => AutopilotProposal(
        summary: _str(j['summary']),
        preview: AutoApplyData.fromJson(
            (j['preview'] as Map?)?.cast<String, dynamic>() ?? const {}),
        checks: _strings(j['checks']),
        options: AutopilotOptions.fromJson(j['options']),
      );
}

// ── Held jobs (waiting for screening answers) ──────────────────────────────

class HeldQuestion {
  final int id;
  final String text;

  /// text | multiple_choice (one option) | checkbox (any options)
  final String type;
  final List<String> options;
  final bool required;

  const HeldQuestion({
    required this.id,
    required this.text,
    required this.type,
    this.options = const [],
    this.required = false,
  });

  factory HeldQuestion.fromJson(Map<String, dynamic> j) => HeldQuestion(
        id: _int(j['id']) ?? 0,
        text: _str(j['text']),
        type: _strOrNull(j['type']) ?? 'text',
        options: _strings(j['options']),
        required: _bool(j['required']),
      );
}

class HeldJob {
  final int holdId;
  final int? jobId;
  final String title;
  final String company;
  final String url;
  final int? match;
  final DateTime? deadline;
  final List<HeldQuestion> questions;

  const HeldJob({
    required this.holdId,
    this.jobId,
    required this.title,
    required this.company,
    this.url = '',
    this.match,
    this.deadline,
    this.questions = const [],
  });

  factory HeldJob.fromJson(Map<String, dynamic> j) => HeldJob(
        holdId: _int(j['hold_id']) ?? 0,
        jobId: _int(j['job_id']),
        title: _str(j['title']),
        company: _str(j['company']),
        url: _str(j['url']),
        match: _int(j['match']),
        deadline: _date(j['deadline']),
        questions: _maps(j['questions']).map(HeldQuestion.fromJson).toList(),
      );
}

class HeldJobsSummary {
  final int count;

  /// The Autopilot chat that asks for these answers.
  final int? conversationId;
  final List<HeldJob> items;

  const HeldJobsSummary({
    this.count = 0,
    this.conversationId,
    this.items = const [],
  });

  factory HeldJobsSummary.fromJson(Map<String, dynamic> j) {
    final items = _maps(j['items']).map(HeldJob.fromJson).toList();
    return HeldJobsSummary(
      count: _int(j['count']) ?? items.length,
      conversationId: _int(j['conversation_id']),
      items: items,
    );
  }
}

// ── Activity ───────────────────────────────────────────────────────────────

/// One thing Nijo did (from chat or the autopilot rule).
class AssistantAction {
  final int id;
  final String tool;

  /// done | failed | pending | cancelled
  final String status;

  /// chat | rule
  final String source;
  final String summary;
  final int? jobId;
  final int? applicationId;
  final int? conversationId;
  final String? error;
  final DateTime? createdAt;

  const AssistantAction({
    required this.id,
    required this.tool,
    required this.status,
    required this.source,
    required this.summary,
    this.jobId,
    this.applicationId,
    this.conversationId,
    this.error,
    this.createdAt,
  });

  factory AssistantAction.fromJson(Map<String, dynamic> j) => AssistantAction(
        id: _int(j['id']) ?? 0,
        tool: _str(j['tool']),
        status: _strOrNull(j['status']) ?? 'done',
        source: _strOrNull(j['source']) ?? 'chat',
        summary: _str(j['summary']),
        jobId: _int(j['job_id']),
        applicationId: _int(j['application_id']),
        conversationId: _int(j['conversation_id']),
        error: _strOrNull(j['error']),
        createdAt: _date(j['created_at']),
      );
}

class ActivityCounts {
  final int total, done, failed, pending;
  const ActivityCounts({
    required this.total,
    required this.done,
    required this.failed,
    required this.pending,
  });

  static ActivityCounts? fromJson(Object? v) {
    if (v is! Map) return null;
    return ActivityCounts(
      total: _int(v['total']) ?? 0,
      done: _int(v['done']) ?? 0,
      failed: _int(v['failed']) ?? 0,
      pending: _int(v['pending']) ?? 0,
    );
  }
}
