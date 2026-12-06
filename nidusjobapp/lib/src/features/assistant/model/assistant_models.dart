// Nijo, the job-seeker AI assistant. Mirrors the web's
// `services/jobseeker/assistant.ts` (backend `assistant/views.py` and the card
// payloads built in `assistant/tools/*.py`). Parsing is lenient: a newer
// backend may add fields or card types, and unknown cards are skipped.

import 'autopilot_models.dart';

int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

bool _bool(Object? v) => v == true;
List<String> _strings(Object? v) => v is List
    ? v.map((e) => '$e'.trim()).where((s) => s.isNotEmpty).toList()
    : const [];
double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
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
      case 'cv_list':
        return AssistantCvListCard(
          cvs: _maps(j['cvs']).map(CvListItem.fromJson).toList(),
          freeSlots: _int(j['free_slots']) ?? 0,
          url: _str(j['url']),
        );
      case 'cv_improved':
        final before = (j['before'] as Map?)?.cast<String, dynamic>() ?? {};
        final after = (j['after'] as Map?)?.cast<String, dynamic>() ?? {};
        return AssistantCvImprovedCard(
          jobTitle: _str(j['job_title']),
          company: _strOrNull(j['company']),
          builderUrl: _str(j['builder_url']),
          beforeName: _strOrNull(before['name']),
          beforeScore: _int(before['score']),
          afterName: _strOrNull(after['name']),
          afterScore: _int(after['score']),
          afterGrade: _strOrNull(after['grade']),
          fixesLeft: [
            for (final f in _maps(j['fixes_left']))
              (check: _str(f['check']), gain: _int(f['gain']) ?? 0),
          ],
          saved: _bool(j['saved']),
        );
      case 'job_compare':
        final jobs = _maps(j['jobs']).map(JobCompareColumn.fromJson).toList();
        return jobs.isEmpty ? null : AssistantJobCompareCard(jobs: jobs);
      case 'job_warning':
        return AssistantJobWarningCard(
          jobId: _int(j['job_id']),
          high: j['level'] == 'high',
          reasons: _strings(j['reasons']),
          title: _str(j['title']),
          company: _str(j['company']),
        );
      case 'memory':
        return AssistantMemoryCard(
          forgot: j['action'] == 'forgot',
          text: _str(j['text']),
        );
      case 'rejection_help':
        return AssistantRejectionHelpCard.fromJson(j);
      case 'salary':
        return AssistantSalaryCard.fromJson(j);
      case 'career_path':
        return AssistantCareerPathCard.fromJson(j);
      case 'auto_apply':
        return AssistantAutoApplyCard(AutoApplyData.fromJson(j));
      case 'autopilot_confirm':
        final id = _int(j['action_id']);
        if (id == null) return null;
        return AssistantAutopilotConfirmCard(
          actionId: id,
          proposal: AutopilotProposal.fromJson(j),
        );
      case 'screening_hold':
        final items = _maps(j['items']).map(HeldJob.fromJson).toList();
        return items.isEmpty ? null : AssistantScreeningHoldCard(items);
      case 'daily_brief':
        return AssistantDailyBriefCard(
          date: _str(j['date']),
          items: _maps(j['items']).map(BriefItem.fromJson).toList(),
        );
      case 'verification':
        return AssistantVerificationCard(
          status: _str(j['status']),
          statusLabel: _str(j['status_label']),
          verified: _bool(j['verified']),
          adminMessage: _str(j['admin_message']),
          documents:
              _maps(j['documents']).map(VerificationCardDoc.fromJson).toList(),
          url: _str(j['url']),
          canEdit: _bool(j['can_edit']),
          canSubmit: _bool(j['can_submit']),
          canResubmit: _bool(j['can_resubmit']),
          deadline: DateTime.tryParse(_str(j['deadline'])),
          // Missing flag = don't nag about the profile.
          eligible: j['eligible'] != false,
          profileCompletion: _int(j['profile_completion']),
          profileMissing: _strings(j['profile_missing']),
          notEligibleReason: _str(j['not_eligible_reason']),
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

  /// Scam shield: "caution" / "high" and why (null = nothing found).
  final JobRisk? risk;

  /// How often this employer replies ("Replies to most applicants").
  final JobReply? reply;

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
    this.risk,
    this.reply,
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
        risk: JobRisk.fromJson(j['risk']),
        reply: JobReply.fromJson(j['reply']),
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

  /// The user's 👍 / 👎 on this answer: up | down | null.
  final String? feedback;

  /// Pinned by the user to find again.
  final bool pinned;

  const AssistantMessage({
    required this.id,
    required this.role,
    required this.content,
    this.cards = const [],
    this.isError = false,
    this.steps = const [],
    this.createdAt,
    this.feedback,
    this.pinned = false,
  });

  bool get isUser => role == 'user';

  AssistantMessage copyWith({String? Function()? feedback, bool? pinned}) =>
      AssistantMessage(
        id: id,
        role: role,
        content: content,
        cards: cards,
        isError: isError,
        steps: steps,
        createdAt: createdAt,
        feedback: feedback != null ? feedback() : this.feedback,
        pinned: pinned ?? this.pinned,
      );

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
        feedback: _strOrNull(j['feedback']),
        pinned: _bool(j['pinned']),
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

/// What the server reports while Nijo works on a message
/// (`POST /assistant/chat/stream/`): a tool starting / finishing, words of
/// the answer, or "start the words again".
sealed class AssistantLiveEvent {
  const AssistantLiveEvent();
}

class LiveStepEvent extends AssistantLiveEvent {
  final String name;
  final String label;
  final bool done;
  final bool ok;
  const LiveStepEvent(
      {required this.name, required this.label, required this.done, this.ok = true});
}

class LiveDeltaEvent extends AssistantLiveEvent {
  final String text;
  const LiveDeltaEvent(this.text);
}

class LiveResetEvent extends AssistantLiveEvent {
  const LiveResetEvent();
}

// ── More cards (web update 2026-11-11) ─────────────────────────────────────

class JobRisk {
  final bool high;
  final List<String> reasons;
  const JobRisk({required this.high, required this.reasons});

  static JobRisk? fromJson(Object? v) {
    if (v is! Map) return null;
    final level = v['level'];
    if (level != 'high' && level != 'caution') return null;
    return JobRisk(high: level == 'high', reasons: _strings(v['reasons']));
  }
}

class JobReply {
  /// good | ok | low
  final String tone;
  final String label;
  const JobReply({required this.tone, required this.label});

  static JobReply? fromJson(Object? v) {
    if (v is! Map) return null;
    final label = _str(v['label']);
    return label.isEmpty ? null : JobReply(tone: _str(v['tone']), label: label);
  }
}

class CvListItem {
  final int id;
  final String name;
  final bool primary;
  final String? uploaded;
  final int? atsScore;
  const CvListItem({
    required this.id,
    required this.name,
    required this.primary,
    this.uploaded,
    this.atsScore,
  });

  factory CvListItem.fromJson(Map<String, dynamic> j) => CvListItem(
        id: _int(j['id']) ?? 0,
        name: _strOrNull(j['name']) ?? _str(j['file']),
        primary: _bool(j['primary']),
        uploaded: _strOrNull(j['uploaded']),
        atsScore: _int(j['ats_score']),
      );
}

/// The user's CVs (ids are for the buttons only, never shown).
class AssistantCvListCard extends AssistantCard {
  final List<CvListItem> cvs;
  final int freeSlots;
  final String url;
  const AssistantCvListCard(
      {required this.cvs, required this.freeSlots, required this.url});
}

/// "Fix my CV for me": the score before and after the rebuild.
class AssistantCvImprovedCard extends AssistantCard {
  final String jobTitle;
  final String? company;
  final String builderUrl;
  final String? beforeName;
  final int? beforeScore;
  final String? afterName;
  final int? afterScore;
  final String? afterGrade;
  final List<({String check, int gain})> fixesLeft;
  final bool saved;
  const AssistantCvImprovedCard({
    required this.jobTitle,
    this.company,
    required this.builderUrl,
    this.beforeName,
    this.beforeScore,
    this.afterName,
    this.afterScore,
    this.afterGrade,
    required this.fixesLeft,
    required this.saved,
  });
}

class JobCompareColumn {
  final int jobId;
  final String title;
  final String company;
  final String url;
  final String? location;
  final String? workMode;
  final String? contractType;
  final double? salaryMin;
  final double? salaryMax;
  final String? currency;
  final int? experienceMin;
  final int? experienceMax;
  final String? education;
  final String? deadline;
  final List<String> skillsHave;
  final List<String> skillsMissing;
  final bool external;
  final bool applied;
  final JobRisk? risk;
  final JobReply? reply;

  const JobCompareColumn({
    required this.jobId,
    required this.title,
    required this.company,
    required this.url,
    this.location,
    this.workMode,
    this.contractType,
    this.salaryMin,
    this.salaryMax,
    this.currency,
    this.experienceMin,
    this.experienceMax,
    this.education,
    this.deadline,
    this.skillsHave = const [],
    this.skillsMissing = const [],
    this.external = false,
    this.applied = false,
    this.risk,
    this.reply,
  });

  factory JobCompareColumn.fromJson(Map<String, dynamic> j) => JobCompareColumn(
        jobId: _int(j['job_id']) ?? 0,
        title: _str(j['title']),
        company: _str(j['company']),
        url: _str(j['url']),
        location: _strOrNull(j['location']),
        workMode: _strOrNull(j['work_mode']),
        contractType: _strOrNull(j['contract_type']),
        salaryMin: _num(j['salary_min']),
        salaryMax: _num(j['salary_max']),
        currency: _strOrNull(j['currency']),
        experienceMin: _int(j['experience_min']),
        experienceMax: _int(j['experience_max']),
        education: _strOrNull(j['education']),
        deadline: _strOrNull(j['deadline']),
        skillsHave: _strings(j['skills_have']),
        skillsMissing: _strings(j['skills_missing']),
        external: _bool(j['external']),
        applied: _bool(j['applied']),
        risk: JobRisk.fromJson(j['risk']),
        reply: JobReply.fromJson(j['reply']),
      );
}

/// Two or three jobs side by side.
class AssistantJobCompareCard extends AssistantCard {
  final List<JobCompareColumn> jobs;
  const AssistantJobCompareCard({required this.jobs});
}

/// Scam shield: why a job looks risky.
class AssistantJobWarningCard extends AssistantCard {
  final int? jobId;
  final bool high;
  final List<String> reasons;
  final String title;
  final String company;
  const AssistantJobWarningCard({
    this.jobId,
    required this.high,
    required this.reasons,
    required this.title,
    required this.company,
  });
}

/// Nijo saved (or forgot) something it remembers for the user.
class AssistantMemoryCard extends AssistantCard {
  final bool forgot;
  final String text;
  const AssistantMemoryCard({required this.forgot, required this.text});
}

/// Why an application was turned down: gaps, tips and better fits.
class AssistantRejectionHelpCard extends AssistantCard {
  final String job;
  final String company;
  final List<String> skillsHave;
  final List<String> skillsMissing;
  final int? experienceNeeded;
  final int experienceYours;
  final String? educationNeeded;
  final bool educationOk;
  final List<String> cvMissingKeywords;
  final List<String> tips;
  final List<AssistantJobItem> betterFits;

  const AssistantRejectionHelpCard({
    required this.job,
    required this.company,
    required this.skillsHave,
    required this.skillsMissing,
    this.experienceNeeded,
    required this.experienceYours,
    this.educationNeeded,
    required this.educationOk,
    required this.cvMissingKeywords,
    required this.tips,
    required this.betterFits,
  });

  factory AssistantRejectionHelpCard.fromJson(Map<String, dynamic> j) {
    final skills = (j['skills'] as Map?)?.cast<String, dynamic>() ?? {};
    final exp = (j['experience'] as Map?)?.cast<String, dynamic>() ?? {};
    final edu = (j['education'] as Map?)?.cast<String, dynamic>() ?? {};
    return AssistantRejectionHelpCard(
      job: _str(j['job']),
      company: _str(j['company']),
      skillsHave: _strings(skills['have']),
      skillsMissing: _strings(skills['missing']),
      experienceNeeded: _int(exp['needed']),
      experienceYours: _int(exp['yours']) ?? 0,
      educationNeeded: _strOrNull(edu['needed']),
      educationOk: edu['ok'] != false,
      cvMissingKeywords: _strings(j['cv_missing_keywords']),
      tips: _strings(j['tips']),
      betterFits:
          _maps(j['better_fits']).map(AssistantJobItem.fromJson).toList(),
    );
  }
}

/// What a job pays on NidusJob (amounts as posted, usually per month).
class AssistantSalaryCard extends AssistantCard {
  final String title;
  final String currency;
  final String? city;

  /// city = only posts in that city; all = everywhere.
  final bool cityOnly;
  final int jobs;
  final double? low;
  final double? median;
  final double? high;
  final double? expected;
  final double? current;
  final double? offered;
  final String note;

  const AssistantSalaryCard({
    required this.title,
    required this.currency,
    this.city,
    required this.cityOnly,
    required this.jobs,
    this.low,
    this.median,
    this.high,
    this.expected,
    this.current,
    this.offered,
    required this.note,
  });

  factory AssistantSalaryCard.fromJson(Map<String, dynamic> j) {
    final yours = (j['yours'] as Map?)?.cast<String, dynamic>() ?? {};
    return AssistantSalaryCard(
      title: _str(j['title']),
      currency: _strOrNull(j['currency']) ?? 'BDT',
      city: _strOrNull(j['city']),
      cityOnly: j['scope'] == 'city',
      jobs: _int(j['jobs']) ?? 0,
      low: _num(j['low']),
      median: _num(j['median']),
      high: _num(j['high']),
      expected: _num(yours['expected']),
      current: _num(yours['current']),
      offered: _num(j['offered']),
      note: _str(j['note']),
    );
  }
}

class CareerStep {
  final String title;
  final String? when;
  final String? why;
  final int openJobs;
  final List<String> skillsHave;
  final List<String> skillsToLearn;
  const CareerStep({
    required this.title,
    this.when,
    this.why,
    required this.openJobs,
    required this.skillsHave,
    required this.skillsToLearn,
  });
}

/// A career roadmap: steps from the model, numbers from real job posts.
class AssistantCareerPathCard extends AssistantCard {
  final String? from;
  final String? target;
  final List<CareerStep> steps;
  final List<({String title, String url})> courses;
  final bool coursesComingSoon;

  const AssistantCareerPathCard({
    this.from,
    this.target,
    required this.steps,
    required this.courses,
    required this.coursesComingSoon,
  });

  factory AssistantCareerPathCard.fromJson(Map<String, dynamic> j) =>
      AssistantCareerPathCard(
        from: _strOrNull(j['from']),
        target: _strOrNull(j['target']),
        steps: [
          for (final s in _maps(j['steps']))
            CareerStep(
              title: _str(s['title']),
              when: _strOrNull(s['when']),
              why: _strOrNull(s['why']),
              openJobs: _int(s['open_jobs']) ?? 0,
              skillsHave: _strings(s['skills_have']),
              skillsToLearn: _strings(s['skills_to_learn']),
            ),
        ],
        courses: [
          for (final c in _maps(j['courses']))
            if (_str(c['url']).isNotEmpty)
              (title: _str(c['title']), url: _str(c['url'])),
        ],
        coursesComingSoon: _bool(j['courses_coming_soon']),
      );
}

/// One line of Nijo's daily brief.
class BriefItem {
  /// held | interview | invitation | new_jobs | autopilot | updates |
  /// closing | rejected
  final String kind;
  final String title;
  final String? detail;
  final List<String> lines;
  final int? jobId;

  /// A page to open.
  final String? url;

  /// A chat message that acts on it ("Help me prepare for…").
  final String? ask;

  const BriefItem({
    required this.kind,
    required this.title,
    this.detail,
    this.lines = const [],
    this.jobId,
    this.url,
    this.ask,
  });

  factory BriefItem.fromJson(Map<String, dynamic> j) => BriefItem(
        kind: _str(j['kind']),
        title: _str(j['title']),
        detail: _strOrNull(j['detail']),
        lines: _strings(j['lines']),
        jobId: _int(j['job_id']),
        url: _strOrNull(j['url']),
        ask: _strOrNull(j['ask']),
      );
}

/// Nijo's daily brief (also on demand: "what's new?").
class AssistantDailyBriefCard extends AssistantCard {
  final String date;
  final List<BriefItem> items;
  const AssistantDailyBriefCard({required this.date, required this.items});
}

/// The verification badge checklist. The app shows a summary and opens the
/// Verification screen for uploads.
class AssistantVerificationCard extends AssistantCard {
  /// e.g. pending | under_review | needs_changes | rejected | approved
  final String status;
  final String statusLabel;
  final bool verified;
  final String adminMessage;
  final List<VerificationCardDoc> documents;
  final String url;

  /// Files may be uploaded / replaced now.
  final bool canEdit;
  final bool canSubmit;
  final bool canResubmit;

  /// The reviewer's deadline for changes.
  final DateTime? deadline;

  /// The profile is complete enough to ask for the badge.
  final bool eligible;
  final int? profileCompletion;
  final List<String> profileMissing;
  final String notEligibleReason;

  const AssistantVerificationCard({
    this.status = '',
    required this.statusLabel,
    required this.verified,
    required this.adminMessage,
    required this.documents,
    required this.url,
    this.canEdit = false,
    this.canSubmit = false,
    this.canResubmit = false,
    this.deadline,
    this.eligible = true,
    this.profileCompletion,
    this.profileMissing = const [],
    this.notEligibleReason = '',
  });
}

/// One document the badge asks for (ID, certificates…), with its files.
class VerificationCardDoc {
  final String docType;
  final String label;

  /// What counts, e.g. "Valid passport", "National ID card".
  final List<String> accepted;

  /// Several files allowed (certificates, experience letters).
  final bool multiple;
  final bool required;
  final List<VerificationCardFile> files;

  const VerificationCardDoc({
    required this.docType,
    required this.label,
    this.accepted = const [],
    this.multiple = false,
    this.required = false,
    this.files = const [],
  });

  List<VerificationCardFile> get uploaded =>
      files.where((f) => f.uploaded).toList();

  factory VerificationCardDoc.fromJson(Map<String, dynamic> j) =>
      VerificationCardDoc(
        docType: _str(j['doc_type']),
        label: _str(j['label']),
        accepted: _strings(j['accepted']),
        multiple: _bool(j['multiple']),
        required: _bool(j['required']),
        files: _maps(j['files']).map(VerificationCardFile.fromJson).toList(),
      );
}

/// One uploaded (or reviewer-requested, still empty) verification file.
class VerificationCardFile {
  final int id;
  final String name;

  /// pending | accepted | rejected
  final String status;
  final String remark;
  final bool uploaded;

  /// May be replaced / removed right now (the server's rule).
  final bool editable;

  /// A slot the reviewer asked for after submitting.
  final bool requested;

  const VerificationCardFile({
    required this.id,
    required this.name,
    this.status = 'pending',
    this.remark = '',
    this.uploaded = false,
    this.editable = false,
    this.requested = false,
  });

  factory VerificationCardFile.fromJson(Map<String, dynamic> j) =>
      VerificationCardFile(
        id: _int(j['id']) ?? 0,
        name: _str(j['name']),
        status: _str(j['status']).isEmpty ? 'pending' : _str(j['status']),
        remark: _str(j['remark']),
        uploaded: _bool(j['uploaded']),
        editable: _bool(j['editable']),
        requested: _bool(j['requested']),
      );
}

// ── Autopilot cards ────────────────────────────────────────────────────────

/// The autopilot rule (a snapshot; the chat's newest one shows it live).
class AssistantAutoApplyCard extends AssistantCard {
  final AutoApplyData state;
  const AssistantAutoApplyCard(this.state);
}

/// "Turn on autopilot?" — every setting, changeable before confirming.
class AssistantAutopilotConfirmCard extends AssistantCard {
  final int actionId;
  final AutopilotProposal proposal;
  const AssistantAutopilotConfirmCard(
      {required this.actionId, required this.proposal});
}

/// Autopilot jobs waiting for the user's screening answers.
class AssistantScreeningHoldCard extends AssistantCard {
  final List<HeldJob> items;
  const AssistantScreeningHoldCard(this.items);
}
