part of 'assistant_cards.dart';

// Autopilot cards in the chat (web: AutoApplyCard, AutopilotConfirmCard,
// ScreeningHoldCard).

// ── Autopilot rule ─────────────────────────────────────────────────────────

/// The chat's newest autopilot card shows the live rule (editable); older
/// ones are snapshots.
class _AutoApplyCard extends ConsumerWidget {
  final AssistantAutoApplyCard card;
  final bool latest;
  const _AutoApplyCard({required this.card, required this.latest});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = latest ? ref.watch(autoApplyProvider).value : null;
    return AppCard(
      child: AutopilotSummary(
        state: live ?? card.state,
        live: live != null,
        note: latest ? null : 'Older settings — the newest autopilot card shows them now.',
      ),
    );
  }
}

// ── "Turn on autopilot?" ───────────────────────────────────────────────────

class _AutopilotConfirmCard extends ConsumerStatefulWidget {
  final AssistantAutopilotConfirmCard card;
  final AssistantActionStatus? decided;

  /// A newer "turn on?" card followed in the chat.
  final bool replaced;
  final ValueChanged<String> onSend;
  final bool sending;

  const _AutopilotConfirmCard({
    required this.card,
    required this.decided,
    required this.replaced,
    required this.onSend,
    required this.sending,
  });

  @override
  ConsumerState<_AutopilotConfirmCard> createState() =>
      _AutopilotConfirmCardState();
}

class _AutopilotConfirmCardState extends ConsumerState<_AutopilotConfirmCard> {
  late AutopilotProposal _view = widget.card.proposal;
  bool _checked = false;
  bool _updating = false;
  bool _updatedNote = false;
  bool _cvsChangedNote = false;

  static const _changes = [
    'Only 2 applications a day',
    'Run it for one week',
    'Only remote jobs',
  ];

  @override
  void didUpdateWidget(_AutopilotConfirmCard old) {
    super.didUpdateWidget(old);
    // The chat reloaded (e.g. the server refreshed the card).
    if (!identical(old.card.proposal, widget.card.proposal)) {
      _view = widget.card.proposal;
    }
  }

  int get _id => widget.card.actionId;

  /// Changes one setting on the waiting card (nothing is switched on).
  Future<String?> _change(Map<String, dynamic> change) async {
    setState(() => _updating = true);
    final result =
        await ref.read(assistantRepositoryProvider).updateProposal(_id, change);
    if (!mounted) return null;
    return result.fold((f) {
      setState(() => _updating = false);
      return f.message;
    }, (fresh) {
      setState(() {
        _view = AutopilotProposal(
          summary: fresh.summary,
          preview: fresh.preview,
          checks: fresh.checks,
          options: fresh.options ?? _view.options,
        );
        _updating = false;
        _checked = false; // look again before turning it on
        _updatedNote = true;
      });
      return null;
    });
  }

  Future<void> _decide(bool confirm) async {
    final chat = ref.read(assistantChatProvider.notifier);
    final error = await chat.decide(_id, confirm: confirm);
    if (!mounted) return;
    if (error != null) {
      context.showErrorSnackBar(confirm
          ? "Couldn't turn on autopilot: $error"
          : "Couldn't cancel: $error");
      return;
    }
    if (ref.read(assistantChatProvider).decisions[_id] == 'pending') {
      // Something changed since the card was made (a CV was deleted or
      // replaced): the server refreshed the card instead. Check it again.
      setState(() {
        _checked = false;
        _cvsChangedNote = true;
      });
      context.showInfoSnackBar(
          'Your CVs changed. Check the card and press “Turn on autopilot” again.');
      return;
    }
    if (confirm) ref.invalidate(autoApplyProvider);
  }

  void _pickCv() {
    final options = _view.options;
    if (options == null || options.cvs.isEmpty) return;
    final p = _view.preview;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('CV autopilot sends', style: AppText.title),
            const SizedBox(height: AppSpacing.s8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  p.cvFollowsPrimary && p.cvRoutes.isEmpty
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppColors.brand700),
              title: const Text('Always my primary CV'),
              subtitle: const Text('Follows whichever CV is primary'),
              onTap: () {
                Navigator.pop(ctx);
                _guard(_change({'use_primary_cv': true}));
              },
            ),
            for (final cv in options.cvs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    !p.cvFollowsPrimary && p.cv == cv.name && p.cvRoutes.isEmpty
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: AppColors.brand700),
                title: Text(cv.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: cv.primary ? const Text('Primary') : null,
                onTap: () {
                  Navigator.pop(ctx);
                  _guard(_change({'resume_id': cv.id}));
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _guard(Future<String?> call) async {
    final error = await call;
    if (error != null && mounted) context.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(assistantChatProvider);
    final status = chat.decisions[_id] ?? widget.decided;
    final busy = chat.deciding.containsKey(_id);
    final settled = const {'done', 'cancelled', 'failed'}.contains(status);

    if (widget.replaced && !settled) {
      return autopilotNotice(
          'Autopilot settings updated — check the newer card below.',
          tone: AppTone.neutral,
          icon: Icons.history_rounded);
    }

    if (settled) {
      final done = status == 'done';
      return AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconTile(
              done ? Icons.rocket_launch_outlined : Icons.do_not_disturb_on_outlined,
              color: done ? AppTone.success.text : AppColors.muted,
              background: done ? AppTone.success.soft : AppColors.sunken,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    done
                        ? 'Autopilot is on'
                        : status == 'failed'
                            ? "Autopilot couldn't be turned on"
                            : 'Autopilot stays off — nothing changed',
                    style: AppText.subtitle,
                  ),
                  Text(
                    done
                        ? "I'll keep applying to new jobs that match you."
                        : status == 'failed'
                            ? 'Please try again, or tell me what to change.'
                            : 'Ask me any time to turn it on.',
                    style: AppText.caption.copyWith(color: AppColors.body),
                  ),
                  if (done)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _TextLink('Autopilot settings',
                          onTap: () => context.push(AutopilotView.routePath)),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final p = _view.preview;
    final o = _view.options;
    final editable = !busy && !_updating;
    final focus = p.focus;
    final limit = p.dailyLimit ?? 0;

    Widget row(int n, IconData icon, String label, String help, Widget value,
            {Widget? action}) =>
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
                    color: AppColors.sunken, shape: BoxShape.circle),
                child: Text('$n',
                    style: AppText.caption.copyWith(
                        color: AppColors.brand950, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 16, color: AppColors.brand700),
                        const SizedBox(width: AppSpacing.s4),
                        Expanded(
                          child: Text(label,
                              style: AppText.label.copyWith(
                                  color: AppColors.title,
                                  fontWeight: FontWeight.w600)),
                        ),
                        ?action,
                      ],
                    ),
                    Text(help,
                        style: AppText.caption.copyWith(color: AppColors.muted)),
                    const SizedBox(height: AppSpacing.s4),
                    value,
                  ],
                ),
              ),
            ],
          ),
        );

    Text strong(String t) => Text(t,
        style: AppText.label
            .copyWith(color: AppColors.title, fontWeight: FontWeight.w600));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.brand600),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.rocket_launch_outlined,
                  size: 16, color: AppColors.brand700),
              const SizedBox(width: AppSpacing.s4),
              Text('TURN ON AUTOPILOT?',
                  style: AppText.micro.copyWith(
                      color: AppColors.brand700, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text.rich(
            const TextSpan(children: [
              TextSpan(text: 'Autopilot is still '),
              TextSpan(text: 'off', style: TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(
                  text: '. Check each setting — tap Change to pick your own — '
                      'then press Turn on autopilot.'),
            ]),
            style: AppText.label.copyWith(color: AppColors.body),
          ),
          if (_updatedNote)
            autopilotNotice('Updated. Have a look again, then tick the box below.',
                tone: AppTone.brand, icon: Icons.check_circle_outline_rounded),
          if (_cvsChangedNote)
            autopilotNotice('Your CVs changed — the card now shows the CVs in '
                'your profile. Check it and turn it on again.'),
          row(1, Icons.speed_rounded, 'Minimum match',
              'Only jobs that fit your profile at least this well.',
              strong('${p.minMatch}% or better'),
              action: editable
                  ? AutopilotEditLink('Change',
                      onTap: () => showMinMatchSheet(context,
                          current: p.minMatch,
                          onSave: (v) => _change({'min_match': v})))
                  : null),
          row(
            2,
            Icons.track_changes_rounded,
            'Kinds of job',
            focus.isEmpty
                ? 'Every new job at or above your minimum match.'
                : 'Matched by meaning — “ML engineer” also finds “machine learning engineer”.',
            focus.isEmpty ? strong('Any job that matches you') : AutopilotFocusChips(focus),
            action: editable
                ? AutopilotEditLink(focus.isEmpty ? 'Pick jobs' : 'Change',
                    onTap: () => showFocusSheet(
                          context,
                          titles: p.titles,
                          categories: [for (final c in p.categories) c.slug],
                          suggested: o?.suggestedTitles ?? const [],
                          onSave: (t, c) => _change(t.isEmpty && c.isEmpty
                              ? {'clear_focus': true}
                              : {'titles': t, 'categories': c}),
                        ))
                : null,
          ),
          row(3, Icons.description_outlined, 'CV',
              'The CV that goes with each application.', autopilotCvList(p),
              action: editable && (o?.cvs.isNotEmpty ?? false)
                  ? AutopilotEditLink('Change', onTap: _pickCv)
                  : null),
          row(
            4,
            Icons.format_quote_rounded,
            'Cover letter',
            p.withCoverLetter
                ? 'Each AI cover letter uses 1 AI credit. Without credits, jobs wait instead of going without one.'
                : 'Applications go with your CV only.',
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final (v, label) in const [(false, 'No cover letter'), (true, 'AI cover letter')])
                  FilterPill(
                    label: label,
                    selected: p.withCoverLetter == v,
                    onTap: !editable || p.withCoverLetter == v
                        ? () {}
                        : () => _guard(_change({'cover_letter': v})),
                  ),
              ],
            ),
          ),
          row(
            5,
            Icons.event_repeat_outlined,
            'How much and how long',
            p.activeUntil != null
                ? 'Switches itself off on ${dayGroupLabel(p.activeUntil!)}.'
                : 'Runs until you stop it.',
            strong(limit > 0
                ? 'Up to $limit application${limit == 1 ? '' : 's'} a day'
                : 'No daily limit'),
            action: editable
                ? AutopilotEditLink('Change',
                    onTap: () => showPaceSheet(
                          context,
                          ownDailyLimit: p.ownDailyLimit ?? p.dailyLimit,
                          maxDailyLimit: o?.maxDailyLimit ?? p.maxDailyLimit ?? 0,
                          activeUntil: p.activeUntil,
                          onSave: (d, r) => _change({
                            'daily_limit': d,
                            'run_for_days': ?r,
                          }),
                        ))
                : null,
          ),
          const SizedBox(height: AppSpacing.s16),
          for (final (icon, text) in const [
            (Icons.auto_awesome_outlined,
                'Only jobs posted from now on — about every hour, I look for new ones.'),
            (Icons.public_rounded,
                "Jobs on company websites are skipped; I'll list them so you can apply yourself."),
            (Icons.hourglass_empty_rounded,
                'Jobs with screening questions wait for your answers — I never make them up.'),
          ])
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 14, color: AppColors.muted),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(text,
                        style: AppText.caption.copyWith(color: AppColors.body)),
                  ),
                ],
              ),
            ),
          for (final c in _view.checks) autopilotNotice(c),
          const SizedBox(height: AppSpacing.s12),
          Text('Or tell me what to change:',
              style: AppText.caption.copyWith(color: AppColors.muted)),
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final c in _changes)
                ActionChip(
                  label: Text(c),
                  labelStyle: AppText.caption.copyWith(color: AppColors.brand950),
                  backgroundColor: AppColors.sunken,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed: widget.sending ? null : () => widget.onSend(c),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          // I've checked
          Material(
            color: _checked ? AppTone.success.soft : AppColors.sunken,
            borderRadius: AppRadius.mdAll,
            child: CheckboxListTile(
              value: _checked,
              onChanged: editable ? (v) => setState(() => _checked = v ?? false) : null,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
              title: Text("I've checked these settings",
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
              subtitle: Text('Autopilot applies for you without asking each time.',
                  style: AppText.caption.copyWith(color: AppColors.muted)),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          FilledButton.icon(
            onPressed: _checked && editable ? () => _decide(true) : null,
            icon: busy && chat.deciding[_id] == true
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.muted),
                  )
                : const Icon(Icons.rocket_launch_outlined, size: 18),
            label: const Text('Turn on autopilot'),
          ),
          const SizedBox(height: AppSpacing.s8),
          OutlinedButton(
            onPressed: editable ? () => _decide(false) : null,
            child: const Text('Not now'),
          ),
          if (!_checked)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: Text('Tick the box above to unlock the button.',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.muted)),
            ),
        ],
      ),
    );
  }
}

// ── Jobs waiting for screening answers ─────────────────────────────────────

class _ScreeningHoldCard extends ConsumerStatefulWidget {
  final AssistantScreeningHoldCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _ScreeningHoldCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  ConsumerState<_ScreeningHoldCard> createState() => _ScreeningHoldCardState();
}

class _ScreeningHoldCardState extends ConsumerState<_ScreeningHoldCard> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(heldJobsProvider).value;
    final waiting = live == null ? null : {for (final i in live.items) i.holdId};
    // Until the live list loads, treat every job as waiting.
    bool pending(int id) => waiting == null || waiting.contains(id);
    final items = widget.card.items;
    final left = items.where((i) => pending(i.holdId)).length;
    final openId = _open ??
        items.where((i) => pending(i.holdId)).map((i) => i.holdId).firstOrNull;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.checklist_rounded,
            title: 'Waiting for your answers',
            trailing: left > 0 ? '$left to answer' : 'All done',
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            "These match you, but employers ask questions only you can answer. "
            "Answer and I'll apply right away.",
            style: AppText.label.copyWith(color: AppColors.body),
          ),
          for (final item in items)
            HeldJobForm(
              key: ValueKey(item.holdId),
              item: item,
              pending: pending(item.holdId),
              open: openId == item.holdId,
              onToggle: () => setState(
                  () => _open = openId == item.holdId ? -1 : item.holdId),
              onSend: widget.onSend,
              sending: widget.sending,
            ),
        ],
      ),
    );
  }
}

/// One held job: its questions, Apply / Help me answer / Skip.
class HeldJobForm extends ConsumerStatefulWidget {
  final HeldJob item;
  final bool pending;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<String>? onSend;
  final bool sending;

  const HeldJobForm({
    super.key,
    required this.item,
    required this.pending,
    required this.open,
    required this.onToggle,
    this.onSend,
    this.sending = false,
  });

  @override
  ConsumerState<HeldJobForm> createState() => _HeldJobFormState();
}

class _HeldJobFormState extends ConsumerState<HeldJobForm> {
  final _text = <int, TextEditingController>{};
  final _picked = <int, Set<String>>{};
  ApplyAppliedItem? _applied;
  bool _skipped = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(int id) =>
      _text.putIfAbsent(id, () => TextEditingController());

  Object? _answer(HeldQuestion q) => switch (q.type) {
        'checkbox' => (_picked[q.id] ?? const <String>{}).toList(),
        'multiple_choice' => _picked[q.id]?.firstOrNull,
        _ => _ctrl(q.id).text.trim(),
      };

  bool _filled(Object? a) => a is String
      ? a.isNotEmpty
      : a is List
          ? a.isNotEmpty
          : false;

  bool get _ready => widget.item.questions
      .every((q) => !q.required || _filled(_answer(q)));

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final answers = [
      for (final q in widget.item.questions)
        if (_filled(_answer(q))) (questionId: q.id, answer: _answer(q)!),
    ];
    final r = await ref
        .read(heldJobsProvider.notifier)
        .answer(widget.item.holdId, answers);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _applied = r.applied;
      _error = r.error;
    });
  }

  Future<void> _skip() async {
    setState(() => _busy = true);
    final error =
        await ref.read(heldJobsProvider.notifier).dismiss(widget.item.holdId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _skipped = error == null;
    });
    if (error != null) context.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final done = _applied != null || _skipped || !widget.pending;
    final meta = [
      if (item.company.isNotEmpty) item.company,
      if (item.match != null) '${item.match}% match',
      if (item.deadline != null) 'closes ${dayGroupLabel(item.deadline!)}',
    ].join(' · ');

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.s12),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        border: Border.all(
            color: widget.open && !done ? AppColors.brand600 : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: done ? null : widget.onToggle,
            borderRadius: AppRadius.mdAll,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, AppSpacing.s8, AppSpacing.s4, AppSpacing.s8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: AppText.label.copyWith(
                                color: AppColors.title,
                                fontWeight: FontWeight.w600),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        if (meta.isNotEmpty)
                          Text(meta,
                              style: AppText.caption
                                  .copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (_applied != null)
                    const AppStatusChip(
                        label: 'Applied',
                        tone: AppTone.success,
                        icon: Icons.check_rounded)
                  else if (done)
                    AppStatusChip(label: _skipped ? 'Skipped' : 'Done')
                  else
                    Icon(
                        widget.open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.muted),
                ],
              ),
            ),
          ),
          if (_applied != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, 0, AppSpacing.s12, AppSpacing.s12),
              child: Text(
                'Sent${_applied!.cv != null ? ' with ${sentWith(_applied!.cv, _applied!.coverLetter)}' : ''}. '
                "It's in your applications now.",
                style: AppText.caption.copyWith(color: AppColors.body),
              ),
            ),
          if (widget.open && !done)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, 0, AppSpacing.s12, AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final q in item.questions) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: q.text),
                        if (q.required)
                          const TextSpan(
                              text: ' *',
                              style: TextStyle(color: AppColors.errorText)),
                      ]),
                      style: AppText.label.copyWith(
                          color: AppColors.title, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    if (q.type == 'text' || q.options.isEmpty)
                      TextField(
                        controller: _ctrl(q.id),
                        enabled: !_busy,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(hintText: 'Your answer'),
                      )
                    else
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        children: [
                          for (final opt in q.options)
                            FilterPill(
                              label: opt,
                              icon: q.type == 'checkbox' &&
                                      (_picked[q.id]?.contains(opt) ?? false)
                                  ? Icons.check_rounded
                                  : null,
                              selected: _picked[q.id]?.contains(opt) ?? false,
                              onTap: _busy
                                  ? () {}
                                  : () => setState(() {
                                        final set = _picked.putIfAbsent(q.id, () => {});
                                        if (q.type == 'checkbox') {
                                          set.contains(opt) ? set.remove(opt) : set.add(opt);
                                        } else {
                                          set
                                            ..clear()
                                            ..add(opt);
                                        }
                                      }),
                            ),
                        ],
                      ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(_error!,
                        style: AppText.caption.copyWith(color: AppColors.errorText)),
                  ],
                  const SizedBox(height: AppSpacing.s12),
                  FilledButton(
                    onPressed: _ready && !_busy ? _submit : null,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.muted),
                          )
                        : const Text('Apply with these answers'),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      if (widget.onSend != null)
                        _TextLink('Help me answer',
                            onTap: widget.sending || _busy
                                ? null
                                : () => widget.onSend!(
                                    'Help me answer the screening questions for '
                                    '"${item.title}" at ${item.company}')),
                      _TextLink('Skip this job', onTap: _busy ? null : _skip),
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
