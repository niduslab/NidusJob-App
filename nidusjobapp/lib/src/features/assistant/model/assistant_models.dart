// Nijo, the job-seeker AI assistant. Mirrors the web's
// `services/jobseeker/assistant.ts` (backend `assistant/views.py` and the card
// payloads built in `assistant/tools/*.py`). Parsing is lenient: a newer
// backend may add fields or card types, and unknown cards are skipped.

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

/// GET /assistant/access/ — always 200; [allowed] / [code] say whether the
/// user may chat.
class AssistantAccess {
  final bool allowed;

  /// '' | upgrade_required | plan_not_included | disabled | not_job_seeker
  final String code;
  final String message;

  /// "Premium (Monthly)"; empty without a paid plan.
  final String plan;

  /// plan | free | credits
  final String? accessSource;

  /// day | month | total
  final String limitPeriod;

  /// Messages per period before credits are used; null = no limit.
  final int? messageLimit;
  final int? planMessagesLeft;
  final int credits;

  /// Everything left (plan messages + credits); null = no limit.
  final int? messagesLeft;
  final bool autoApplyAvailable;
  final int? autoApplyMinMatch;

  const AssistantAccess({
    required this.allowed,
    this.code = '',
    this.message = '',
    this.plan = '',
    this.accessSource,
    this.limitPeriod = 'day',
    this.messageLimit,
    this.planMessagesLeft,
    this.credits = 0,
    this.messagesLeft,
    this.autoApplyAvailable = false,
    this.autoApplyMinMatch,
  });

  /// Switched off by NidusJob or not a job seeker: hide every entry point.
  bool get hidden => code == 'disabled' || code == 'not_job_seeker';

  /// A paid plan would unlock it.
  bool get canUpgrade =>
      code == 'upgrade_required' || code == 'plan_not_included';

  factory AssistantAccess.fromJson(Map<String, dynamic> j) {
    // Older backends sent only the daily numbers (0 = no limit).
    final hasLimit = j.containsKey('message_limit');
    final legacyLimit = _int(j['daily_message_limit']) ?? 0;
    final limit = hasLimit
        ? _int(j['message_limit'])
        : (legacyLimit > 0 ? legacyLimit : null);
    final credits = _int(j['credits']) ?? 0;
    int? planLeft = _int(j['plan_messages_left']);
    if (planLeft == null && limit != null) {
      final used = _int(j['messages_today']) ?? _int(j['messages_used']) ?? 0;
      planLeft = (limit - used).clamp(0, limit);
    }
    final left = _int(j['messages_left']) ??
        (limit == null ? null : (planLeft ?? 0) + credits);
    return AssistantAccess(
      allowed: _bool(j['allowed']),
      code: _str(j['code']),
      message: _str(j['message']),
      plan: _str(j['plan']),
      accessSource: _strOrNull(j['access_source']),
      limitPeriod: _strOrNull(j['limit_period']) ?? 'day',
      messageLimit: limit,
      planMessagesLeft: planLeft,
      credits: credits,
      messagesLeft: left,
      autoApplyAvailable: _bool(j['auto_apply_available']),
      autoApplyMinMatch: _int(j['auto_apply_min_match']),
    );
  }

  /// "12 messages left today", "3 left this month + 20 credits",
  /// "8 message credits left"; null = no limit (or no access).
  String? get allowanceLabel {
    if (!allowed || messageLimit == null) return null;
    final left = messagesLeft ?? 0;
    final when = switch (limitPeriod) {
      'month' => ' this month',
      'total' => '',
      _ => ' today',
    };
    String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';
    if (accessSource == 'credits') return '${plural(left, 'message credit')} left';
    if (credits > 0) {
      return '${planMessagesLeft ?? 0} left$when + ${plural(credits, 'credit')}';
    }
    return '${plural(left, 'message')} left$when';
  }

  /// Out of messages until the period resets (or credits are added).
  bool get outOfMessages =>
      allowed && messageLimit != null && (messagesLeft ?? 0) <= 0;
}

// ── Cards ──────────────────────────────────────────────────────────────────

sealed class AssistantCard {
  const AssistantCard();

  /// Null for card types this build doesn't know (a newer backend).
  static AssistantCard? fromJson(Map<String, dynamic> j) {
    switch (j['type']) {
      case 'jobs':
        return AssistantJobsCard(
          title: _str(j['title']),
          items: _maps(j['items']).map(AssistantJobItem.fromJson).toList(),
        );
      case 'applications':
        return AssistantApplicationsCard(
          title: _str(j['title']),
          items: _maps(j['items'])
              .map(AssistantApplicationItem.fromJson)
              .toList(),
        );
      case 'apply_result':
        return AssistantApplyResultCard(
          applied: _maps(j['applied']).map(ApplyAppliedItem.fromJson).toList(),
          skipped: _maps(j['skipped']).map(ApplySkippedItem.fromJson).toList(),
          stopped: _str(j['stopped']),
          minMatch: _int(j['min_match']),
        );
      case 'confirm':
        final id = _int(j['action_id']);
        if (id == null) return null;
        return AssistantConfirmCard(
          actionId: id,
          summary: _str(j['summary']),
          tool: _str(j['tool']),
        );
      case 'link':
        final url = _strOrNull(j['url']);
        if (url == null) return null;
        return AssistantLinkCard(url: url, label: _str(j['label']));
      case 'cv_attachment':
        return AssistantCvAttachmentCard(
          name: _str(j['name']),
          file: _str(j['file']),
        );
      case 'interview_prep':
        return AssistantInterviewPrepCard(
          jobId: _int(j['job_id']),
          title: _str(j['title']),
          company: _str(j['company']),
          count: _int(j['count']) ?? 0,
          preview: (j['preview'] is List)
              ? (j['preview'] as List).map(_str).where((s) => s.isNotEmpty).toList()
              : const [],
        );
      case 'profile_completion':
        return AssistantProfileCompletionCard(
          percent: _int(j['percent']),
          url: _str(j['url']),
        );
      default:
        return null;
    }
  }
}

class AssistantJobItem {
  final int jobId;
  final String title;
  final String company;
  final String? location;

  /// YYYY-MM-DD
  final String? posted;
  final bool external;
  final bool applied;

  /// Web path, e.g. `/jobs/<slug>`
  final String url;

  /// Profile → job match %, 0–100 (recommendations only).
  final int? match;

  const AssistantJobItem({
    required this.jobId,
    required this.title,
    required this.company,
    this.location,
    this.posted,
    this.external = false,
    this.applied = false,
    this.url = '',
    this.match,
  });

  factory AssistantJobItem.fromJson(Map<String, dynamic> j) => AssistantJobItem(
        jobId: _int(j['job_id']) ?? 0,
        title: _str(j['title']),
        company: _str(j['company']),
        location: _strOrNull(j['location']),
        posted: _strOrNull(j['posted']),
        external: _bool(j['external']),
        applied: _bool(j['applied']),
        url: _str(j['url']),
        match: _int(j['match']),
      );
}

class AssistantJobsCard extends AssistantCard {
  final String title;
  final List<AssistantJobItem> items;
  const AssistantJobsCard({required this.title, required this.items});
}

class AssistantApplicationItem {
  final int applicationId;
  final int jobId;
  final String title;
  final String company;

  /// Raw application_status, e.g. "under_review".
  final String status;
  final String? applied;
  final String url;

  const AssistantApplicationItem({
    required this.applicationId,
    required this.jobId,
    required this.title,
    required this.company,
    required this.status,
    this.applied,
    this.url = '',
  });

  factory AssistantApplicationItem.fromJson(Map<String, dynamic> j) =>
      AssistantApplicationItem(
        applicationId: _int(j['application_id']) ?? 0,
        jobId: _int(j['job_id']) ?? 0,
        title: _str(j['title']),
        company: _str(j['company']),
        status: _str(j['status']),
        applied: _strOrNull(j['applied']),
        url: _str(j['url']),
      );
}

class AssistantApplicationsCard extends AssistantCard {
  final String title;
  final List<AssistantApplicationItem> items;
  const AssistantApplicationsCard({required this.title, required this.items});
}

class ApplyAppliedItem {
  final int? jobId;
  final String title;
  final String company;
  final int? match;
  final String url;
  final int? applicationId;

  /// Name of the CV that was sent.
  final String? cv;

  /// The job-focus title / category this job matched.
  final String? focus;

  /// ai | own | null
  final String? coverLetter;

  const ApplyAppliedItem({
    this.jobId,
    required this.title,
    required this.company,
    this.match,
    this.url = '',
    this.applicationId,
    this.cv,
    this.focus,
    this.coverLetter,
  });

  factory ApplyAppliedItem.fromJson(Map<String, dynamic> j) => ApplyAppliedItem(
        jobId: _int(j['job_id']),
        title: _str(j['title']),
        company: _str(j['company']),
        match: _int(j['match']),
        url: _str(j['url']),
        applicationId: _int(j['application_id']),
        cv: _strOrNull(j['cv']),
        focus: _strOrNull(j['focus']),
        coverLetter: _strOrNull(j['cover_letter']),
      );
}

class ApplySkippedItem {
  final int? jobId;
  final String title;
  final String company;
  final int? match;
  final String url;

  /// external | screening | closed | already_applied | daily_limit | quota |
  /// profile | no_cv | cover_letter | error
  final String reason;
  final String detail;

  /// A single-job apply that failed early may only carry this.
  final String error;

  const ApplySkippedItem({
    this.jobId,
    this.title = '',
    this.company = '',
    this.match,
    this.url = '',
    this.reason = '',
    this.detail = '',
    this.error = '',
  });

  factory ApplySkippedItem.fromJson(Map<String, dynamic> j) => ApplySkippedItem(
        jobId: _int(j['job_id']),
        title: _str(j['title']),
        company: _str(j['company']),
        match: _int(j['match']),
        url: _str(j['url']),
        reason: _str(j['reason']),
        detail: _str(j['detail']),
        error: _str(j['error']),
      );
}

class AssistantApplyResultCard extends AssistantCard {
  final List<ApplyAppliedItem> applied;
  final List<ApplySkippedItem> skipped;

  /// '' | daily_limit | max_jobs | quota | profile | no_cv | cover_letter
  final String stopped;
  final int? minMatch;

  const AssistantApplyResultCard({
    required this.applied,
    required this.skipped,
    this.stopped = '',
    this.minMatch,
  });
}

/// Nijo wants the user's OK before acting (e.g. applying).
class AssistantConfirmCard extends AssistantCard {
  final int actionId;
  final String summary;
  final String tool;
  const AssistantConfirmCard({
    required this.actionId,
    required this.summary,
    required this.tool,
  });
}

class AssistantLinkCard extends AssistantCard {
  final String url;
  final String label;
  const AssistantLinkCard({required this.url, required this.label});
}

/// On the user's own message: the CV they attached with it.
class AssistantCvAttachmentCard extends AssistantCard {
  final String name;
  final String file;
  const AssistantCvAttachmentCard({required this.name, required this.file});
}

/// Interview questions from the Smart Guide.
class AssistantInterviewPrepCard extends AssistantCard {
  final int? jobId;
  final String title;
  final String company;
  final int count;
  final List<String> preview;
  const AssistantInterviewPrepCard({
    this.jobId,
    required this.title,
    required this.company,
    required this.count,
    required this.preview,
  });
}

class AssistantProfileCompletionCard extends AssistantCard {
  final int? percent;
  final String url;
  const AssistantProfileCompletionCard({this.percent, this.url = ''});
}

// ── Messages & conversations ───────────────────────────────────────────────

/// One tool Nijo ran for an answer ("Searching jobs").
class AssistantStep {
  final String label;
  final bool ok;
  const AssistantStep({required this.label, required this.ok});

  factory AssistantStep.fromJson(Map<String, dynamic> j) => AssistantStep(
        label: _strOrNull(j['label']) ?? _str(j['name']),
        ok: j['ok'] != false,
      );
}

class AssistantMessage {
  final int id;

  /// user | assistant
  final String role;
  final String content;
  final List<AssistantCard> cards;
  final bool isError;
  final List<AssistantStep> steps;
  final DateTime? createdAt;

  const AssistantMessage({
    required this.id,
    required this.role,
    required this.content,
    this.cards = const [],
    this.isError = false,
    this.steps = const [],
    this.createdAt,
  });

  bool get isUser => role == 'user';

  factory AssistantMessage.fromJson(Map<String, dynamic> j) => AssistantMessage(
        id: _int(j['id']) ?? 0,
        role: _str(j['role']),
        content: _str(j['content']),
        cards: _maps(j['cards'])
            .map(AssistantCard.fromJson)
            .whereType<AssistantCard>()
            .toList(),
        isError: _bool(j['is_error']),
        steps: _maps(j['steps']).map(AssistantStep.fromJson).toList(),
        createdAt: DateTime.tryParse(_str(j['created_at']))?.toLocal(),
      );

  /// The CV the user attached to this message, if any.
  AssistantCvAttachmentCard? get attachment =>
      cards.whereType<AssistantCvAttachmentCard>().firstOrNull;
}

class AssistantConversationSummary {
  final int id;
  final String title;
  final DateTime? updatedAt;
  const AssistantConversationSummary({
    required this.id,
    required this.title,
    this.updatedAt,
  });

  factory AssistantConversationSummary.fromJson(Map<String, dynamic> j) =>
      AssistantConversationSummary(
        id: _int(j['id']) ?? 0,
        title: _strOrNull(j['title']) ?? 'Chat',
        updatedAt: DateTime.tryParse(_str(j['updated_at']))?.toLocal(),
      );
}

class AssistantConversation {
  final int id;
  final String title;
  final List<AssistantMessage> messages;
  const AssistantConversation({
    required this.id,
    required this.title,
    required this.messages,
  });

  factory AssistantConversation.fromJson(Map<String, dynamic> j) =>
      AssistantConversation(
        id: _int(j['id']) ?? 0,
        title: _str(j['title']),
        messages: _maps(j['messages']).map(AssistantMessage.fromJson).toList(),
      );
}

/// POST /assistant/chat/ → the conversation and [user message, reply].
class AssistantChatResponse {
  final int conversationId;
  final String title;
  final List<AssistantMessage> messages;
  const AssistantChatResponse({
    required this.conversationId,
    required this.title,
    required this.messages,
  });

  factory AssistantChatResponse.fromJson(Map<String, dynamic> j) {
    final conv = (j['conversation'] as Map?)?.cast<String, dynamic>() ?? {};
    return AssistantChatResponse(
      conversationId: _int(conv['id']) ?? 0,
      title: _str(conv['title']),
      messages: _maps(j['messages']).map(AssistantMessage.fromJson).toList(),
    );
  }
}

/// done | failed | pending | cancelled
typedef AssistantActionStatus = String;
