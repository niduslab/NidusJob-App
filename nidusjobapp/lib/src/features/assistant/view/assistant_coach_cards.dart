part of 'assistant_cards.dart';

// Cards from the web's Nijo update (2026-11-11): CV list, rebuilt CV, job
// comparison, scam shield, memory, rejection help, salary, career path,
// daily brief and verification. Same data and actions as the web cards
// (`Assistant/cards/*.tsx`), drawn with the app's design system.

/// "৳45,000" (BDT) or "USD 1,200".
String _money(double? n, String currency) {
  if (n == null) return '—';
  final digits = n.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return currency.toUpperCase() == 'BDT' ? '৳$buf' : '$currency $buf';
}

/// A skill the user has (green ✓) or still needs (amber).
Widget _skillChips(List<String> have, List<String> need) => Wrap(
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s4,
      children: [
        for (final s in have)
          AppStatusChip(label: s, tone: AppTone.success, icon: Icons.check_rounded),
        for (final s in need)
          AppStatusChip(label: s, tone: AppTone.warning, icon: Icons.add_rounded),
      ],
    );

Widget _bullets(List<String> items, {Color color = AppColors.body}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 7, 8, 0),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                ),
                Expanded(
                  child: Text(t, style: AppText.label.copyWith(color: color)),
                ),
              ],
            ),
          ),
      ],
    );

Widget _subhead(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12, bottom: AppSpacing.s4),
      child: Text(text,
          style: AppText.label.copyWith(
              color: AppColors.title, fontWeight: FontWeight.w600)),
    );

AppTone _scoreTone(int score) => score >= 80
    ? AppTone.success
    : score >= 60
        ? AppTone.warning
        : AppTone.error;

/// Scam-shield chip for a job ("Looks like a scam" / "Check first").
Widget _riskChip(JobRisk r) => AppStatusChip(
      label: r.high ? 'Looks like a scam' : 'Check first',
      tone: r.high ? AppTone.error : AppTone.warning,
      icon: Icons.gpp_maybe_outlined,
    );

AppTone _replyTone(JobReply r) => switch (r.tone) {
      'good' => AppTone.success,
      'low' => AppTone.warning,
      _ => AppTone.neutral,
    };

// ── CV list ────────────────────────────────────────────────────────────────

class _CvListCard extends ConsumerWidget {
  final AssistantCvListCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _CvListCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.description_outlined,
            title: 'Your CVs',
            trailing: card.freeSlots > 0
                ? '${card.freeSlots} free slot${card.freeSlots == 1 ? '' : 's'}'
                : 'All slots used',
          ),
          if (card.cvs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: Text('No CVs uploaded yet.',
                  style: AppText.label.copyWith(color: AppColors.body)),
            ),
          for (final (i, cv) in card.cvs.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cv.name,
                      style: AppText.label.copyWith(
                          color: AppColors.title, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppSpacing.s4),
                  Wrap(
                    spacing: AppSpacing.s4,
                    runSpacing: AppSpacing.s4,
                    children: [
                      if (cv.primary)
                        const AppStatusChip(label: 'Primary', tone: AppTone.brand),
                      if (cv.atsScore != null)
                        AppStatusChip(
                            label: 'ATS ${cv.atsScore}',
                            tone: _scoreTone(cv.atsScore!)),
                      if (cv.uploaded != null)
                        AppStatusChip(label: 'Added ${formatDay(cv.uploaded)}'),
                    ],
                  ),
                  Wrap(
                    children: [
                      _TextLink('Check ATS score',
                          onTap: sending
                              ? null
                              : () => onSend(
                                  'Check the ATS score of my CV "${cv.name}"')),
                      if (!cv.primary)
                        _TextLink('Make primary',
                            onTap: sending
                                ? null
                                : () => onSend(
                                    'Make my CV "${cv.name}" the primary one')),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 1, color: AppColors.border),
          Align(
            alignment: Alignment.centerLeft,
            child: _TextLink('Open your CVs',
                onTap: () => openAssistantLink(context, ref,
                    card.url.isEmpty ? '/jobseeker/resume' : card.url)),
          ),
        ],
      ),
    );
  }
}

// ── CV rebuilt ("Fix my CV for me") ────────────────────────────────────────

class _CvImprovedCard extends ConsumerWidget {
  final AssistantCvImprovedCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _CvImprovedCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget score(String label, int? value, {String? grade}) => Expanded(
          child: Column(
            children: [
              Text(label,
                  style: AppText.caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpacing.s4),
              Text(value == null ? '—' : '$value',
                  style: AppText.display.copyWith(
                      color: value == null
                          ? AppColors.muted
                          : _scoreTone(value).text)),
              if (grade != null)
                Text(grade,
                    style: AppText.caption.copyWith(color: AppColors.body)),
            ],
          ),
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.auto_fix_high_outlined,
            title: [
              'CV rebuilt for ${card.jobTitle}',
              if (card.company != null) card.company!,
            ].join(' · '),
          ),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              score('Before', card.beforeScore),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
              score('After', card.afterScore, grade: card.afterGrade),
            ],
          ),
          if (card.fixesLeft.isNotEmpty) ...[
            _subhead('Still worth fixing'),
            for (final f in card.fixesLeft)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(f.check,
                          style: AppText.label.copyWith(color: AppColors.body)),
                    ),
                    if (f.gain > 0)
                      AppStatusChip(label: '+${f.gain}', tone: AppTone.success),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            children: [
              if (card.saved && card.afterName != null)
                _TextLink('Make it my primary CV',
                    onTap: sending
                        ? null
                        : () => onSend(
                            'Make my CV "${card.afterName}" the primary one')),
              if (card.builderUrl.isNotEmpty)
                _TextLink('Open in CV builder',
                    onTap: () =>
                        openAssistantLink(context, ref, card.builderUrl)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Job comparison ─────────────────────────────────────────────────────────

class _JobCompareCard extends ConsumerWidget {
  final AssistantJobCompareCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _JobCompareCard(
      {required this.card, required this.onSend, required this.sending});

  static String _range(int? a, int? b, String unit) {
    if (a == null && b == null) return 'Not stated';
    if (a != null && b != null && a != b) return '$a–$b $unit';
    return '${a ?? b} $unit';
  }

  static String _salary(JobCompareColumn j) {
    final c = j.currency ?? 'BDT';
    if ((j.salaryMin ?? 0) <= 0 && (j.salaryMax ?? 0) <= 0) return 'Not stated';
    if ((j.salaryMin ?? 0) > 0 && (j.salaryMax ?? 0) > 0) {
      return '${_money(j.salaryMin, c)} – ${_money(j.salaryMax, c)}';
    }
    return _money((j.salaryMin ?? 0) > 0 ? j.salaryMin : j.salaryMax, c);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget row(String label, Widget value) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(),
                  style: AppText.micro.copyWith(
                      color: AppColors.muted, letterSpacing: 0.4)),
              const SizedBox(height: 2),
              value,
            ],
          ),
        );
    Text text(String? v) => Text(v == null || v.isEmpty ? 'Not stated' : v,
        style: AppText.label.copyWith(color: AppColors.title));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: Row(
            children: [
              const AppIconTile(Icons.compare_arrows_rounded, size: 32),
              const SizedBox(width: AppSpacing.s12),
              const Expanded(child: Text('Side by side', style: AppText.subtitle)),
              Text('Swipe to compare',
                  style: AppText.caption.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, j) in card.jobs.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s8),
                  SizedBox(
                    width: 232,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: () => openAssistantLink(context, ref, j.url,
                                jobId: j.jobId),
                            child: Text(j.title,
                                style: AppText.label.copyWith(
                                    color: AppColors.title,
                                    fontWeight: FontWeight.w600),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ),
                          Text(j.company,
                              style: AppText.caption
                                  .copyWith(color: AppColors.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          row('Location', text(j.location)),
                          row('Work mode', text(j.workMode)),
                          row('Salary', text(_salary(j))),
                          row('Experience',
                              text(_range(j.experienceMin, j.experienceMax, 'yrs'))),
                          row('Education', text(j.education)),
                          row('Deadline', text(formatDay(j.deadline))),
                          if (j.skillsHave.isNotEmpty || j.skillsMissing.isNotEmpty)
                            row('Skills', _skillChips(j.skillsHave, j.skillsMissing)),
                          row(
                            'Employer replies',
                            j.reply == null
                                ? Text('Not enough history yet',
                                    style: AppText.label
                                        .copyWith(color: AppColors.muted))
                                : AppStatusChip(
                                    label: j.reply!.label,
                                    tone: _replyTone(j.reply!)),
                          ),
                          row(
                            'Safety',
                            j.risk == null
                                ? const AppStatusChip(
                                    label: 'Nothing worrying found',
                                    tone: AppTone.success)
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _riskChip(j.risk!),
                                      _bullets(j.risk!.reasons),
                                    ],
                                  ),
                          ),
                          const Spacer(),
                          const SizedBox(height: AppSpacing.s8),
                          if (j.applied)
                            const AppStatusChip(
                                label: 'Applied',
                                tone: AppTone.success,
                                icon: Icons.check_rounded)
                          else if (j.external)
                            _TextLink('Apply on site',
                                onTap: () => openAssistantLink(
                                    context, ref, j.url,
                                    jobId: j.jobId))
                          else
                            _TextLink('Apply',
                                onTap: sending
                                    ? null
                                    : () => onSend(
                                        'Apply to "${j.title}" (job id ${j.jobId})')),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Scam shield ────────────────────────────────────────────────────────────

class _JobWarningCard extends StatelessWidget {
  final AssistantJobWarningCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _JobWarningCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context) {
    final tone = card.high ? AppTone.error : AppTone.warning;
    final name = [
      if (card.title.isNotEmpty) '"${card.title}"' else 'this job',
      if (card.company.isNotEmpty) 'at ${card.company}',
    ].join(' ');
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: tone.text.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gpp_maybe_outlined, color: tone.text),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.high
                      ? 'This job looks like a scam'
                      : 'Check this job before you apply',
                  style: AppText.subtitle.copyWith(color: tone.text),
                ),
                _bullets(card.reasons),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Never pay money or share an OTP, PIN or password to get a job.',
                  style: AppText.label
                      .copyWith(color: tone.text, fontWeight: FontWeight.w600),
                ),
                Wrap(
                  children: [
                    if (card.jobId != null)
                      _TextLink('Report this job',
                          onTap: sending
                              ? null
                              : () => onSend(
                                  'Report $name (job id ${card.jobId}) as a scam')),
                    _TextLink('Find safer jobs',
                        onTap: sending
                            ? null
                            : () => onSend('Find safer jobs like this one')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Memory ─────────────────────────────────────────────────────────────────

class _MemoryCard extends StatelessWidget {
  final AssistantMemoryCard card;
  const _MemoryCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
              card.forgot
                  ? Icons.bookmark_remove_outlined
                  : Icons.bookmark_added_outlined,
              size: 18,
              color: AppColors.brand700),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: card.forgot
                      ? "Okay, I won't remember that. "
                      : 'Remembered: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: card.text,
                  style: card.forgot
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
              ]),
              style: AppText.label.copyWith(color: AppColors.body),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Rejection help ─────────────────────────────────────────────────────────

class _RejectionHelpCard extends ConsumerWidget {
  final AssistantRejectionHelpCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _RejectionHelpCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needed = card.experienceNeeded;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.volunteer_activism_outlined,
            title: [card.job, if (card.company.isNotEmpty) card.company].join(' · '),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: const BoxDecoration(
              color: AppColors.sunken,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                const NijoAvatar(
                    size: 40, mood: NijoMood.empathetic, animate: false),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    "Not this time — and that's okay. Here's what the job asked "
                    'for next to your profile, so the next one goes better.',
                    style: AppText.label.copyWith(color: AppColors.body),
                  ),
                ),
              ],
            ),
          ),
          if (card.skillsHave.isNotEmpty || card.skillsMissing.isNotEmpty) ...[
            _subhead('Skills the job asked for'),
            _skillChips(card.skillsHave, card.skillsMissing),
          ],
          if (needed != null && needed > 0) ...[
            _subhead('Experience'),
            Text(
              'Needed $needed year${needed == 1 ? '' : 's'} · you have '
              '${card.experienceYours}',
              style: AppText.label.copyWith(color: AppColors.body),
            ),
          ],
          if (card.educationNeeded != null) ...[
            _subhead('Education'),
            Row(
              children: [
                Icon(
                    card.educationOk
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 16,
                    color: card.educationOk
                        ? AppColors.success
                        : AppColors.warningText),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(card.educationNeeded!,
                      style: AppText.label.copyWith(color: AppColors.body)),
                ),
              ],
            ),
          ],
          if (card.cvMissingKeywords.isNotEmpty) ...[
            _subhead('Words your CV is missing'),
            Wrap(
              spacing: AppSpacing.s4,
              runSpacing: AppSpacing.s4,
              children: [
                for (final k in card.cvMissingKeywords) AppStatusChip(label: k),
              ],
            ),
          ],
          if (card.tips.isNotEmpty) ...[
            _subhead('Next time'),
            _bullets(card.tips),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: _TextLink('Help me tailor my CV',
                onTap: sending
                    ? null
                    : () => onSend(
                        'Help me tailor my CV for ${card.job} at ${card.company}')),
          ),
          if (card.betterFits.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.border),
            _subhead('Jobs that fit you better'),
            for (final j in card.betterFits)
              InkWell(
                onTap: () =>
                    openAssistantLink(context, ref, j.url, jobId: j.jobId),
                borderRadius: AppRadius.smAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(j.title,
                                style: AppText.label.copyWith(
                                    color: AppColors.title,
                                    fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(j.company,
                                style: AppText.caption
                                    .copyWith(color: AppColors.muted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      if (j.match != null)
                        AppStatusChip(
                            label: '${j.match}% match',
                            tone: _matchTone(j.match!)),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ── Salary ─────────────────────────────────────────────────────────────────

class _SalaryCard extends StatelessWidget {
  final AssistantSalaryCard card;
  const _SalaryCard({required this.card});

  @override
  Widget build(BuildContext context) {
    final low = card.low, high = card.high, median = card.median;
    final where = card.cityOnly && card.city != null
        ? 'in ${card.city}'
        : 'across NidusJob';
    final markers = [
      if (card.expected != null) ('You expect', card.expected!),
      if (card.current != null) ('You earn now', card.current!),
      if (card.offered != null) ('Offered', card.offered!),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(icon: Icons.payments_outlined, title: 'Pay for ${card.title}'),
          const SizedBox(height: AppSpacing.s4),
          Text('From ${card.jobs} job post${card.jobs == 1 ? '' : 's'} $where',
              style: AppText.caption.copyWith(color: AppColors.muted)),
          if (median != null) ...[
            const SizedBox(height: AppSpacing.s16),
            Text('Typical', style: AppText.caption.copyWith(color: AppColors.muted)),
            Text(_money(median, card.currency), style: AppText.headline),
          ],
          if (low != null && high != null && high > low) ...[
            const SizedBox(height: AppSpacing.s12),
            // Range bar: the middle half of posts, with the user's numbers.
            LayoutBuilder(builder: (context, c) {
              double x(double v) =>
                  ((v - low) / (high - low)).clamp(0.0, 1.0) * c.maxWidth;
              return SizedBox(
                height: 14,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      top: 4,
                      bottom: 4,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: AppColors.brand100,
                          borderRadius: AppRadius.fullAll,
                        ),
                      ),
                    ),
                    if (median != null)
                      Positioned(
                        left: x(median) - 2,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 4, color: AppColors.brand700),
                      ),
                    for (final m in markers)
                      Positioned(
                        left: x(m.$2) - 6,
                        top: 1,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.warningText, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: AppSpacing.s4),
            Row(
              children: [
                Text(_money(low, card.currency),
                    style: AppText.caption.copyWith(color: AppColors.body)),
                const Spacer(),
                Text(_money(high, card.currency),
                    style: AppText.caption.copyWith(color: AppColors.body)),
              ],
            ),
          ],
          for (final m in markers)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.warningText, width: 2),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${m.$1}: '),
                        TextSpan(
                          text: _money(m.$2, card.currency),
                          style: const TextStyle(
                              color: AppColors.title,
                              fontWeight: FontWeight.w600),
                        ),
                      ]),
                      style: AppText.label.copyWith(color: AppColors.body),
                    ),
                  ),
                ],
              ),
            ),
          if (card.note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            Text(card.note,
                style: AppText.caption.copyWith(color: AppColors.muted)),
          ],
        ],
      ),
    );
  }
}

// ── Career path ────────────────────────────────────────────────────────────

class _CareerPathCard extends ConsumerWidget {
  final AssistantCareerPathCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _CareerPathCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = card.target ?? (card.steps.isEmpty ? '' : card.steps.last.title);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.route_outlined,
            title: target.isEmpty ? 'Your career path' : 'Path to $target',
          ),
          if (card.from != null) ...[
            const SizedBox(height: AppSpacing.s4),
            Text('From ${card.from}',
                style: AppText.caption.copyWith(color: AppColors.muted)),
          ],
          for (final (i, s) in card.steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brand950,
                      shape: BoxShape.circle,
                    ),
                    child: Text('${i + 1}',
                        style: AppText.caption.copyWith(
                            color: AppColors.surface,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.title,
                            style: AppText.label.copyWith(
                                color: AppColors.title,
                                fontWeight: FontWeight.w600)),
                        Text(
                          [
                            if (s.when != null) s.when!,
                            s.openJobs > 0
                                ? '${s.openJobs} open job${s.openJobs == 1 ? '' : 's'}'
                                : 'No open jobs with this title right now',
                          ].join(' · '),
                          style: AppText.caption.copyWith(color: AppColors.muted),
                        ),
                        if (s.why != null) ...[
                          const SizedBox(height: AppSpacing.s4),
                          Text(s.why!,
                              style: AppText.label.copyWith(color: AppColors.body)),
                        ],
                        if (s.skillsHave.isNotEmpty || s.skillsToLearn.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s8),
                          _skillChips(s.skillsHave, s.skillsToLearn),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (card.courses.isNotEmpty) ...[
            _subhead('Courses'),
            for (final c in card.courses)
              Align(
                alignment: Alignment.centerLeft,
                child: _TextLink(c.title,
                    onTap: () => openAssistantLink(context, ref, c.url)),
              ),
          ] else if (card.coursesComingSoon) ...[
            const SizedBox(height: AppSpacing.s12),
            Text('Courses from Career College are coming soon.',
                style: AppText.caption.copyWith(color: AppColors.muted)),
          ],
          if (card.steps.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: _TextLink('Find jobs for the first step',
                  onTap: sending
                      ? null
                      : () => onSend(
                          'Find jobs for the first step: ${card.steps.first.title}')),
            ),
        ],
      ),
    );
  }
}

// ── Daily brief ────────────────────────────────────────────────────────────

class _DailyBriefCard extends ConsumerWidget {
  final AssistantDailyBriefCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _DailyBriefCard(
      {required this.card, required this.onSend, required this.sending});

  /// Icon, tone, chat-action label and open-link label per kind (web KIND).
  static (IconData, AppTone, String?, String?) _kind(String k) => switch (k) {
        'held' => (Icons.checklist_rounded, AppTone.warning, null, 'Answer now'),
        'interview' =>
          (Icons.event_outlined, AppTone.brand, 'Prepare with me', 'Details'),
        'invitation' => (Icons.mail_outline_rounded, AppTone.brand, null, 'Pick a time'),
        'new_jobs' => (Icons.work_outline_rounded, AppTone.success, 'Apply to these', null),
        'autopilot' =>
          (Icons.rocket_launch_outlined, AppTone.brand, null, 'See applications'),
        'updates' =>
          (Icons.notifications_none_rounded, AppTone.neutral, null, 'See applications'),
        'closing' => (Icons.hourglass_bottom_rounded, AppTone.error, 'Apply now', 'View job'),
        'rejected' =>
          (Icons.volunteer_activism_outlined, AppTone.neutral, 'Ask Nijo why', null),
        _ => (Icons.circle_notifications_outlined, AppTone.neutral, null, 'Open'),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.wb_sunny_outlined,
            title: 'Your daily brief',
            trailing: formatDay(card.date),
          ),
          if (card.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: Text('Nothing new today.',
                  style: AppText.label.copyWith(color: AppColors.body)),
            ),
          for (final item in card.items)
            Builder(builder: (context) {
              final (icon, tone, askLabel, openLabel) = _kind(item.kind);
              final ask = item.ask;
              final url = item.url;
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIconTile(icon,
                        size: 32, color: tone.text, background: tone.soft),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title,
                              style: AppText.label.copyWith(
                                  color: AppColors.title,
                                  fontWeight: FontWeight.w600)),
                          if (item.detail != null)
                            Text(item.detail!,
                                style: AppText.caption
                                    .copyWith(color: AppColors.body)),
                          if (item.lines.isNotEmpty) _bullets(item.lines),
                          Wrap(
                            children: [
                              if (ask != null)
                                _TextLink(askLabel ?? 'Ask Nijo',
                                    onTap: sending ? null : () => onSend(ask)),
                              if (url != null &&
                                  resolveAssistantLink(url) != null)
                                _TextLink(openLabel ?? 'Open',
                                    onTap: () =>
                                        openAssistantLink(context, ref, url)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ── Verification badge ─────────────────────────────────────────────────────

/// The verification badge as a checklist in the chat: status, what the
/// reviewer said, the profile requirement, and every document with an
/// Upload / Replace / Add another button (web: VerificationCard). After an
/// upload Nijo is told, re-checks and answers with the updated checklist;
/// Submit asks Nijo to send the request.
class _VerificationCard extends ConsumerStatefulWidget {
  final AssistantVerificationCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _VerificationCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  ConsumerState<_VerificationCard> createState() => _VerificationCardState();
}

class _VerificationCardState extends ConsumerState<_VerificationCard> {
  static const _maxMb = 10;
  static const _types = ['pdf', 'jpg', 'jpeg', 'png'];

  /// The document being uploaded (its doc_type).
  String? _uploading;
  final _justUploaded = <String>{};

  /// What a document's button does now, or null when nothing can be done.
  static ({String label, int? documentId})? _action(
      VerificationCardDoc doc, bool canEdit) {
    if (!canEdit) return null;
    final uploaded = doc.uploaded;
    final requested =
        doc.files.where((f) => f.requested && !f.uploaded).firstOrNull;
    if (requested != null) return (label: 'Upload', documentId: requested.id);
    if (uploaded.isEmpty) return (label: 'Upload', documentId: null);
    final fixable =
        uploaded.any((f) => f.editable && f.status == 'rejected');
    if (fixable && !doc.multiple) return (label: 'Replace', documentId: null);
    if (doc.multiple && uploaded.any((f) => f.editable)) {
      return (label: 'Add another', documentId: null);
    }
    if (!doc.multiple && uploaded.every((f) => f.editable)) {
      return (label: 'Replace', documentId: null);
    }
    return null;
  }

  Future<void> _upload(VerificationCardDoc doc, int? documentId) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _types,
      withData: true,
    );
    final file = picked?.files.single;
    if (!mounted || file == null) return;
    final ext = file.extension?.toLowerCase() ?? '';
    final problem = !_types.contains(ext)
        ? 'Please choose a PDF, JPG or PNG file.'
        : file.size == 0
            ? 'That file is empty.'
            : file.size > _maxMb * 1024 * 1024
                ? 'That file is over $_maxMb MB.'
                : null;
    if (problem != null) {
      context.showErrorSnackBar("Can't upload this file. $problem");
      return;
    }
    setState(() => _uploading = doc.docType);
    final r = await VerificationRepository(dio: ref.read(dioProvider))
        .upload(file, docType: doc.docType, documentId: documentId);
    if (!mounted) return;
    setState(() => _uploading = null);
    r.fold(
      (f) => context.showErrorSnackBar(
          'Could not upload your ${doc.label.toLowerCase()}. ${f.message}'),
      (_) {
        setState(() => _justUploaded.add(doc.docType));
        ref.invalidate(verificationProvider);
        context.showSuccessSnackBar('${doc.label} uploaded');
        // Tell Nijo, so it re-checks and moves on to the next step.
        widget.onSend('I uploaded my ${doc.label.toLowerCase()} '
            "(${file.name}) for verification. What's next?");
      },
    );
  }

  AppTone get _tone {
    final s = widget.card.status;
    if (widget.card.verified || s == 'verified') return AppTone.success;
    if (s == 'rejected') return AppTone.error;
    if (s == 'additional_required' || s.contains('change')) {
      return AppTone.warning;
    }
    if (s.isEmpty || s == 'not_requested') return AppTone.neutral;
    return AppTone.brand;
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final required = card.documents.where((d) => d.required).toList();
    final done = required
        .where((d) =>
            _justUploaded.contains(d.docType) || d.uploaded.isNotEmpty)
        .length;
    final busy = widget.sending || _uploading != null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIconTile(Icons.verified_outlined, size: 32),
              const SizedBox(width: AppSpacing.s12),
              const Expanded(
                  child: Text('Verification badge', style: AppText.subtitle)),
              if (card.statusLabel.isNotEmpty)
                AppStatusChip(label: card.statusLabel, tone: _tone),
            ],
          ),
          if (card.verified)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: Text(
                "You're verified — employers see the badge on your profile "
                'and applications.',
                style: AppText.label.copyWith(color: AppColors.body),
              ),
            )
          else ...[
            if (required.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: done / required.length,
                            strokeWidth: 4,
                            backgroundColor: AppColors.border,
                            color: AppColors.brand700,
                          ),
                          Text('$done/${required.length}',
                              style: AppText.micro.copyWith(
                                  color: AppColors.brand700,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        done == required.length
                            ? 'All required documents are in.'
                            : '${required.length - done} required document'
                                '${required.length - done == 1 ? '' : 's'} to go.',
                        style: AppText.label.copyWith(color: AppColors.body),
                      ),
                    ),
                  ],
                ),
              ),
            if (card.adminMessage.isNotEmpty)
              _Notice(
                icon: Icons.warning_amber_rounded,
                tone: AppTone.warning,
                text: 'From the reviewer: ${card.adminMessage}'
                    '${card.deadline != null ? ' (by ${formatDay(card.deadline!.toIso8601String())})' : ''}',
              ),
            if (!card.eligible)
              _Notice(
                icon: Icons.person_outline_rounded,
                tone: AppTone.brand,
                text: [
                  card.notEligibleReason.isNotEmpty
                      ? card.notEligibleReason
                      : 'Your profile has to be complete first.',
                  if (card.profileCompletion != null)
                    'Profile: ${card.profileCompletion}%.',
                  if (card.profileMissing.isNotEmpty)
                    'Missing: ${card.profileMissing.join(', ')}',
                ].join(' '),
                actionLabel: 'Complete your profile',
                onAction: () =>
                    openAssistantLink(context, ref, '/jobseeker/my-profile'),
              ),
            for (final doc in card.documents)
              _DocRow(
                doc: doc,
                action: _action(doc, card.canEdit),
                busy: _uploading == doc.docType,
                disabled: busy,
                fresh: _justUploaded.contains(doc.docType),
                onUpload: (id) => _upload(doc, id),
              ),
            if (card.canEdit)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: Text(
                  'PDF, JPG or PNG, up to $_maxMb MB each. Only NidusJob\'s '
                  'reviewers see these files.',
                  style: AppText.caption.copyWith(color: AppColors.muted),
                ),
              ),
            if (card.canSubmit ||
                (card.canResubmit && done == required.length))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12),
                child: FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => widget.onSend('Submit my verification for review'),
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  label: Text(card.canResubmit
                      ? 'Resubmit for review'
                      : 'Submit for review'),
                ),
              ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: _TextLink(
                card.verified
                    ? 'View verification'
                    : 'Open the verification page',
                onTap: () => openAssistantLink(context, ref,
                    card.url.isEmpty ? '/jobseeker/verification' : card.url)),
          ),
        ],
      ),
    );
  }
}

/// A tinted note inside the verification card, with an optional link.
class _Notice extends StatelessWidget {
  final IconData icon;
  final AppTone tone;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _Notice({
    required this.icon,
    required this.tone,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(color: tone.soft, borderRadius: AppRadius.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: tone.text),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: AppText.caption.copyWith(color: tone.text)),
                if (actionLabel != null && onAction != null)
                  _TextLink('$actionLabel →', onTap: onAction),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One document: label, Required / Optional, what counts, its files and
/// their review state, and the Upload / Replace / Add another button.
class _DocRow extends StatelessWidget {
  final VerificationCardDoc doc;
  final ({String label, int? documentId})? action;
  final bool busy;
  final bool disabled;
  final bool fresh;
  final ValueChanged<int?> onUpload;
  const _DocRow({
    required this.doc,
    required this.action,
    required this.busy,
    required this.disabled,
    required this.fresh,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    final files = doc.uploaded;
    final a = action;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.s8),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.s8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(doc.label,
                        style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600)),
                    Text(doc.required ? 'Required' : 'Optional',
                        style: AppText.micro.copyWith(
                            color: doc.required
                                ? AppColors.warningText
                                : AppColors.muted,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
                if (doc.accepted.isNotEmpty)
                  Text(doc.accepted.join(' · '),
                      style: AppText.caption.copyWith(color: AppColors.muted)),
                if (files.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
                    child: Text(
                      fresh ? 'Uploaded just now' : 'Not uploaded yet',
                      style: AppText.caption.copyWith(
                          color: fresh
                              ? AppColors.brand700
                              : doc.required
                                  ? AppColors.warningText
                                  : AppColors.subtle),
                    ),
                  ),
                for (final f in files) _FileLine(file: f),
              ],
            ),
          ),
          if (a != null) ...[
            const SizedBox(width: AppSpacing.s8),
            Semantics(
              label: '${a.label}: ${doc.label}',
              button: true,
              excludeSemantics: true,
              child: files.isEmpty
                  ? FilledButton.icon(
                      onPressed: disabled ? null : () => onUpload(a.documentId),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s12)),
                      icon: _icon(),
                      label: Text(busy ? 'Uploading…' : a.label),
                    )
                  : OutlinedButton.icon(
                      onPressed: disabled ? null : () => onUpload(a.documentId),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s12)),
                      icon: _icon(),
                      label: Text(busy ? 'Uploading…' : a.label),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _icon() => busy
      ? const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2))
      : const Icon(Icons.upload_file_rounded, size: 16);
}

/// "passport.pdf · Accepted", and the reviewer's remark if rejected.
class _FileLine extends StatelessWidget {
  final VerificationCardFile file;
  const _FileLine({required this.file});

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (file.status) {
      'accepted' => (Icons.check_circle_outline_rounded, AppColors.success, 'Accepted'),
      'rejected' => (Icons.cancel_outlined, AppColors.errorText, 'Rejected'),
      _ => (Icons.schedule_rounded, AppColors.brand700, 'Uploaded'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                child: Text(file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.body)),
              ),
              const SizedBox(width: AppSpacing.s4),
              Text(label,
                  style: AppText.caption
                      .copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
          if (file.remark.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 18),
              child: Text(file.remark,
                  style: AppText.caption.copyWith(color: AppColors.errorText)),
            ),
        ],
      ),
    );
  }
}
