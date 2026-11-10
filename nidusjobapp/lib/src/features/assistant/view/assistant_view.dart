import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_cards.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_hero.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Nijo, the job-seeker AI assistant (web: `/jobseeker/assistant`).
/// `?ask=` types a question into the box (never sent on its own); `?c=`
/// opens a saved chat.
class AssistantView extends ConsumerStatefulWidget {
  static const routePath = '/assistant';

  final String? ask;
  final int? conversationId;

  const AssistantView({super.key, this.ask, this.conversationId});

  /// Route location with an optional prefilled question.
  static String location({String? ask, int? conversationId}) =>
      Uri(path: routePath, queryParameters: {
        if (ask != null && ask.isNotEmpty) 'ask': ask,
        if (conversationId != null) 'c': '$conversationId',
      }).toString();

  @override
  ConsumerState<AssistantView> createState() => _AssistantViewState();
}

class _AssistantViewState extends ConsumerState<AssistantView> {
  static const _cvMaxBytes = 5 * 1024 * 1024;

  late final TextEditingController _draft =
      TextEditingController(text: widget.ask ?? '');
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _lastQuestionKey = GlobalKey();

  /// CV upload in progress: (file name, 0–1).
  (String, double)? _upload;

  @override
  void initState() {
    super.initState();
    final id = widget.conversationId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(assistantChatProvider.notifier).open(id);
      });
    }
    if (widget.ask != null && widget.ask!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  void _send(String text, {int? resumeId, String? attachmentName}) {
    final chat = ref.read(assistantChatProvider);
    if (text.trim().isEmpty || chat.sending) return;
    _toBottom();
    ref
        .read(assistantChatProvider.notifier)
        .send(text, resumeId: resumeId, attachmentName: attachmentName);
  }

  void _sendDraft() {
    final text = _draft.text;
    if (text.trim().isEmpty) return;
    _draft.clear();
    setState(() {});
    _send(text);
  }

  void _newChat() {
    ref.read(assistantChatProvider.notifier).newChat();
    _draft.clear();
    setState(() {});
    _focus.requestFocus();
  }

  Future<void> _attachCv() async {
    if (_upload != null || ref.read(assistantChatProvider).sending) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx'],
    );
    final file = picked?.files.singleOrNull;
    if (file == null || !mounted) return;
    final problem = file.size == 0
        ? 'That file is empty.'
        : file.size > _cvMaxBytes
            ? 'That file is over 5 MB. Please choose a smaller file.'
            : file.path == null
                ? "Couldn't read that file."
                : null;
    if (problem != null) {
      context.showErrorSnackBar(problem);
      return;
    }
    setState(() => _upload = (file.name, 0));
    final result = await ref.read(assistantRepositoryProvider).uploadCv(
          file.path!,
          file.name,
          onProgress: (p) {
            if (mounted) setState(() => _upload = (file.name, p));
          },
        );
    if (!mounted) return;
    setState(() => _upload = null);
    result.fold(
      (f) => context.showErrorSnackBar(
        f.message,
        action: f.code == 'slots_full'
            ? SnackBarAction(
                label: 'Help me choose',
                onPressed: () => _send(
                    'My 3 CV slots are full. Which CV should I delete so I can upload a new one?'),
              )
            : null,
      ),
      (cv) {
        final note = _draft.text.trim();
        _draft.clear();
        _send(
          note.isNotEmpty
              ? note
              : 'I just uploaded my CV "${cv.name}". What can you do with it?',
          resumeId: cv.id,
          attachmentName: cv.name,
        );
      },
    );
  }

  void _openHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _HistorySheet(
        onNew: () {
          Navigator.pop(context);
          _newChat();
        },
        onOpen: (id) {
          Navigator.pop(context);
          ref.read(assistantChatProvider.notifier).open(id);
        },
      ),
    );
  }

  // ── Scrolling ────────────────────────────────────────────────────────────

  void _toBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      animate
          ? _scroll.animateTo(end, duration: AppMotion.base, curve: AppMotion.enter)
          : _scroll.jumpTo(end);
    });
  }

  /// A new answer: bring its question to the top so the answer reads down.
  void _toLastQuestion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _lastQuestionKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(ctx,
          duration: AppMotion.base, curve: AppMotion.enter, alignment: 0);
    });
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    ref.listen(assistantChatProvider, (prev, next) {
      if (prev == null) return;
      final opened = prev.loading && !next.loading;
      final answered = next.messages.length > prev.messages.length &&
          prev.sending &&
          !next.sending;
      if (answered) {
        _toLastQuestion();
      } else if (opened) {
        _toBottom(animate: false);
      } else if (next.pending?.error != null && prev.pending?.error == null) {
        _toBottom();
      }
    });

    final access = ref.watch(assistantAccessProvider);
    final chat = ref.watch(assistantChatProvider);
    final data = access.value;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _NijoAppBar(
        mood: _headerMood(chat),
        thinking: chat.sending,
        chatTitle: data?.allowed == true && !chat.isNew
            ? (chat.title.isEmpty ? 'Chat' : chat.title)
            : null,
        onTitleTap: _openHistory,
        actions: [
          if (data?.allowed == true) ...[
            IconButton(
              tooltip: 'Chat history',
              onPressed: _openHistory,
              icon: const Icon(Icons.history_rounded, color: AppColors.title),
            ),
            IconButton(
              tooltip: 'New chat',
              onPressed: chat.isNew && !chat.sending ? null : _newChat,
              icon: const Icon(Icons.add_comment_outlined),
              color: AppColors.title,
              disabledColor: AppColors.subtle,
            ),
          ],
        ],
      ),
      body: switch (access) {
        AsyncValue(:final value?) when value.allowed => _chat(value, chat),
        AsyncValue(:final value?) => _UpgradeBody(access: value),
        AsyncValue(:final error?) when !access.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.invalidate(assistantAccessProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  /// The header's Nijo: listening while typing, thinking while working,
  /// otherwise how the last answer went (a celebration settles to a smile).
  NijoMood _headerMood(AssistantChatState chat) {
    if (chat.sending) return NijoMood.thinking;
    if (chat.pending?.error != null) return NijoMood.concerned;
    if (_draft.text.trim().isNotEmpty) return NijoMood.listening;
    final mood = _lastAnswerMood(chat.messages);
    return mood == NijoMood.celebrate ? NijoMood.happy : mood;
  }

  static NijoMood _lastAnswerMood(List<AssistantMessage> messages) {
    final i = messages.lastIndexWhere((m) => !m.isUser);
    if (i < 0) return NijoMood.idle;
    return moodForAnswer(messages[i], _questionBefore(messages, i));
  }

  static String? _questionBefore(List<AssistantMessage> messages, int i) {
    for (var j = i - 1; j >= 0; j--) {
      if (messages[j].isUser) return messages[j].content;
    }
    return null;
  }

  Widget _chat(AssistantAccess access, AssistantChatState chat) {
    final showWelcome = chat.isNew && chat.pending == null;
    final Widget body;
    if (chat.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (chat.loadError != null) {
      body = chat.notFound
          ? AppEmptyState(
              icon: Icons.forum_outlined,
              title: "This chat couldn't be found",
              message: 'It may have been deleted.',
              actionLabel: 'Start a new chat',
              onAction: _newChat,
            )
          : AppErrorState(
              message: chat.loadError!,
              onRetry: () => ref.read(assistantChatProvider.notifier).reload(),
            );
    } else if (showWelcome) {
      body = _Welcome(
        access: access,
        name: _firstName(),
        listening: _draft.text.trim().isNotEmpty,
        onPick: _send,
      );
    } else {
      body = _thread(chat);
    }

    return Column(
      children: [
        Expanded(child: body),
        if (chat.loadError == null)
          _Composer(
            controller: _draft,
            focusNode: _focus,
            sending: chat.sending,
            upload: _upload,
            // The welcome screen shows it as a pill already.
            footer: showWelcome && !access.outOfMessages
                ? null
                : access.allowanceLabel,
            outOfMessages: access.outOfMessages,
            onChanged: () => setState(() {}),
            onSend: _sendDraft,
            onAttach: _attachCv,
          ),
      ],
    );
  }

  String _firstName() {
    final name = ref.read(authProvider).value?.name.trim() ?? '';
    return name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
  }

  Widget _thread(AssistantChatState chat) {
    final messages = chat.messages;
    final lastUser = messages.lastIndexWhere((m) => m.isUser);
    final last = messages.isEmpty ? null : messages.last;
    final pending = chat.pending;

    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s24),
      children: [
        for (final (i, m) in messages.indexed)
          if (m.isUser)
            _UserMessage(
              key: i == lastUser && pending == null ? _lastQuestionKey : null,
              text: m.content,
              attachment: m.attachment?.name,
            )
          else
            _Answer(
              message: m,
              mood: moodForAnswer(m, _questionBefore(messages, i)),
              live: identical(m, last) && pending == null,
              thread: messages,
              sending: chat.sending,
              onSend: _send,
              followUps: identical(m, last) && pending == null
                  ? followUpsFor(m.cards)
                  : const [],
              retryText: identical(m, last) && m.isError && i > 0
                  ? messages
                      .sublist(0, i)
                      .lastWhere((x) => x.isUser,
                          orElse: () => const AssistantMessage(
                              id: 0, role: 'user', content: ''))
                      .content
                  : null,
            ),
        if (pending != null) ...[
          _UserMessage(
            text: pending.text,
            attachment: pending.attachmentName,
          ),
          if (pending.error == null)
            _Thinking(steps: thinkingStepsFor(pending.text))
          else
            _SendError(
              message: pending.error!,
              retryable: pending.retryable,
              onRetry: () => ref.read(assistantChatProvider.notifier).retry(),
              onDismiss: () =>
                  ref.read(assistantChatProvider.notifier).dismissError(),
            ),
        ],
      ],
    );
  }
}

// ── App bar ────────────────────────────────────────────────────────────────

class _NijoAppBar extends StatelessWidget implements PreferredSizeWidget {
  final NijoMood mood;
  final bool thinking;

  /// The open chat's title (null for a new chat); tapping opens the list.
  final String? chatTitle;
  final VoidCallback onTitleTap;
  final List<Widget> actions;
  const _NijoAppBar({
    required this.mood,
    required this.thinking,
    required this.chatTitle,
    required this.onTitleTap,
    required this.actions,
  });

  static const _titleBar = 44.0;

  @override
  Size get preferredSize => Size.fromHeight(
      kToolbarHeight + (chatTitle == null ? 0 : _titleBar));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 20, color: AppColors.title),
        onPressed: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          NijoAvatar(size: 36, mood: mood),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(
                  children: [
                    Flexible(
                      child: Text('Nijo',
                          style: AppText.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    SizedBox(width: 6),
                    NijoBetaBadge(),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: thinking ? AppColors.brand600 : AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        thinking ? 'Thinking…' : 'Online · ready to help',
                        style: AppText.caption.copyWith(color: AppColors.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [...actions, const SizedBox(width: AppSpacing.s4)],
      bottom: chatTitle == null
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(_titleBar),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s8),
                child: Center(
                  child: Material(
                    color: AppColors.sunken,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onTitleTap,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s12, 6, AppSpacing.s8, 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                chatTitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(
                                    color: AppColors.title,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            const Icon(Icons.expand_more_rounded,
                                size: 18, color: AppColors.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

// ── Welcome ────────────────────────────────────────────────────────────────

class _Starter {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Starter(this.icon, this.title, this.subtitle);
}

class _Welcome extends StatelessWidget {
  final AssistantAccess access;
  final String name;
  final bool listening;
  final ValueChanged<String> onPick;
  const _Welcome({
    required this.access,
    required this.name,
    required this.listening,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final min = access.autoApplyMinMatch;
    final starters = [
      const _Starter(Icons.search_rounded, 'Find jobs that match me',
          'Ranked by how well they fit your profile'),
      _Starter(Icons.send_rounded, 'Apply to the jobs that match me',
          min != null ? 'Every match at $min%+ in one go' : 'Every good match in one go'),
      const _Starter(Icons.person_search_outlined,
          "What's missing from my profile?", 'The gaps that cost you matches'),
      const _Starter(Icons.checklist_rounded, 'How are my applications going?',
          'Statuses, replies and next steps'),
      const _Starter(Icons.event_outlined, 'Any interview invitations?',
          "What's scheduled or waiting on you"),
      const _Starter(Icons.description_outlined, 'Check my CV for ATS',
          'How well your CV reads to hiring software'),
    ];
    final greeting = greetingFor(DateTime.now());
    final allowance = access.allowanceLabel;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s24, AppSpacing.s16, AppSpacing.s24),
      children: [
        // Nijo with his two orbits, like the web (drops in, says hello).
        Center(
          child: NijoHero(size: 104, name: name, listening: listening),
        ),
        const SizedBox(height: AppSpacing.s16),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: name.isEmpty ? greeting : '$greeting, '),
            if (name.isNotEmpty)
              TextSpan(
                  text: name,
                  style: const TextStyle(color: AppColors.brand700)),
            const TextSpan(text: '.'),
          ]),
          textAlign: TextAlign.center,
          style: AppText.headline,
        ),
        const SizedBox(height: AppSpacing.s4),
        Text('I can find jobs, apply for you when you ask and check your profile.',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.body)),
        if (allowance != null) ...[
          const SizedBox(height: AppSpacing.s12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.fullAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded,
                      size: 14, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(allowance,
                        style: AppText.caption.copyWith(color: AppColors.body)),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.s24),
        Text('TRY ASKING',
            style: AppText.micro
                .copyWith(color: AppColors.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.s8),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, s) in starters.indexed) ...[
                if (i > 0)
                  const Divider(
                      height: 1, indent: 68, color: AppColors.border),
                InkWell(
                  onTap: () => onPick(s.title),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                    child: Row(
                      children: [
                        AppIconTile(s.icon),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.title,
                                  style: AppText.label.copyWith(
                                      color: AppColors.title,
                                      fontWeight: FontWeight.w600)),
                              Text(s.subtitle,
                                  style: AppText.caption
                                      .copyWith(color: AppColors.muted)),
                            ],
                          ),
                        ),
                        const Icon(Icons.north_east_rounded,
                            size: 18, color: AppColors.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Text(
          'Nijo is in beta and can make mistakes — check important details '
          'before you rely on them.',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}

// ── Messages ───────────────────────────────────────────────────────────────

class _UserMessage extends StatelessWidget {
  final String text;
  final String? attachment;
  const _UserMessage({super.key, required this.text, this.attachment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s16),
      child: Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.82),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: AppColors.brand950,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: SelectableText(text,
                    style: AppText.body.copyWith(color: AppColors.surface)),
              ),
              if (attachment != null) ...[
                const SizedBox(height: AppSpacing.s4),
                _AttachmentChip(name: attachment!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentChip extends StatelessWidget {
  final String name;
  const _AttachmentChip({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s8, AppSpacing.s4, AppSpacing.s12, AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.description_outlined,
              size: 16, color: AppColors.brand700),
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: AppText.caption.copyWith(
                        color: AppColors.title, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text('Added to your CVs',
                    style: AppText.micro.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  final AssistantMessage message;
  final NijoMood mood;

  /// The newest answer: its Nijo moves (older ones stay still).
  final bool live;
  final List<AssistantMessage> thread;
  final bool sending;
  final ValueChanged<String> onSend;
  final List<String> followUps;
  final String? retryText;

  const _Answer({
    required this.message,
    required this.mood,
    required this.live,
    required this.thread,
    required this.sending,
    required this.onSend,
    required this.followUps,
    this.retryText,
  });

  @override
  Widget build(BuildContext context) {
    final error = message.isError;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              NijoAvatar(size: 32, mood: mood, animate: live),
              const SizedBox(width: AppSpacing.s8),
              Text('Nijo',
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          if (message.content.trim().isNotEmpty)
            error
                ? Container(
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: const BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: AssistantRichText(message.content,
                        color: AppColors.errorText),
                  )
                : AssistantRichText(message.content),
          AssistantCards(
            message: message,
            thread: thread,
            onSend: onSend,
            sending: sending,
          ),
          _AnswerFooter(
            message: message,
            retryText: retryText,
            sending: sending,
            onSend: onSend,
          ),
          if (followUps.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s4),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final f in followUps)
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.subdirectory_arrow_right_rounded,
                        size: 16, color: AppColors.brand700),
                    label: Text(f),
                    labelStyle: AppText.label.copyWith(color: AppColors.brand950),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.borderStrong),
                    shape: const StadiumBorder(),
                    onPressed: sending ? null : () => onSend(f),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "What I did" (the tools Nijo ran), Copy, and Try again on an error.
class _AnswerFooter extends StatefulWidget {
  final AssistantMessage message;
  final String? retryText;
  final bool sending;
  final ValueChanged<String> onSend;
  const _AnswerFooter({
    required this.message,
    required this.retryText,
    required this.sending,
    required this.onSend,
  });

  @override
  State<_AnswerFooter> createState() => _AnswerFooterState();
}

class _AnswerFooterState extends State<_AnswerFooter> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final steps = widget.message.steps;
    final retry = widget.retryText;
    final muted = TextButton.styleFrom(
      foregroundColor: AppColors.muted,
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w500),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (steps.isNotEmpty)
              TextButton.icon(
                style: muted,
                onPressed: () => setState(() => _open = !_open),
                icon: Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18),
                label: Text(
                    'What I did · ${steps.length} step${steps.length == 1 ? '' : 's'}'),
              ),
            if (widget.message.content.trim().isNotEmpty)
              IconButton(
                tooltip: 'Copy',
                iconSize: 18,
                color: AppColors.muted,
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: plainText(widget.message.content)));
                  if (context.mounted) context.showCopiedSnackBar();
                },
                icon: const Icon(Icons.copy_rounded),
              ),
            if (retry != null && retry.isNotEmpty)
              TextButton.icon(
                style: muted.copyWith(
                    foregroundColor:
                        const WidgetStatePropertyAll(AppColors.brand700)),
                onPressed: widget.sending ? null : () => widget.onSend(retry),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try again'),
              ),
          ],
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s12, 0, 0, AppSpacing.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: Row(
                      children: [
                        Icon(
                          s.ok
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          size: 16,
                          color: s.ok ? AppColors.success : AppColors.error,
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: Text(s.label,
                              style: AppText.caption
                                  .copyWith(color: AppColors.body)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// While a reply is on its way: the step Nijo is probably on.
class _Thinking extends StatefulWidget {
  final List<String> steps;
  const _Thinking({required this.steps});

  @override
  State<_Thinking> createState() => _ThinkingState();
}

class _ThinkingState extends State<_Thinking> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2400), (t) {
      if (_i >= widget.steps.length - 1) {
        t.cancel();
        return;
      }
      setState(() => _i++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: Semantics(
        liveRegion: true,
        label: 'Nijo is working',
        child: Row(
          children: [
            const NijoAvatar(size: 32, mood: NijoMood.thinking),
            const SizedBox(width: AppSpacing.s8),
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.brand600),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppMotion.base,
                // Keep the step text left-aligned while it cross-fades.
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                child: Text(
                  '${widget.steps[_i]}…',
                  key: ValueKey(_i),
                  style: AppText.label.copyWith(color: AppColors.body),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SendError extends StatelessWidget {
  final String message;
  final bool retryable;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;
  const _SendError({
    required this.message,
    required this.retryable,
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s12, AppSpacing.s4, AppSpacing.s4),
      decoration: const BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 18, color: AppColors.errorText),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(message,
                    style: AppText.label.copyWith(color: AppColors.errorText)),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onDismiss,
                style: TextButton.styleFrom(foregroundColor: AppColors.body),
                child: const Text('Dismiss'),
              ),
              if (retryable)
                TextButton(
                  onPressed: onRetry,
                  style:
                      TextButton.styleFrom(foregroundColor: AppColors.errorText),
                  child: const Text('Try again'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Composer ───────────────────────────────────────────────────────────────

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final (String, double)? upload;
  final String? footer;
  final bool outOfMessages;
  final VoidCallback onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.upload,
    required this.footer,
    required this.outOfMessages,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
  });

  @override
  Widget build(BuildContext context) {
    final busy = sending || upload != null;
    final canSend =
        !busy && !outOfMessages && controller.text.trim().isNotEmpty;
    const noBorder = OutlineInputBorder(
      borderRadius: AppRadius.lgAll,
      borderSide: BorderSide.none,
    );
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4, AppSpacing.s8, AppSpacing.s12, AppSpacing.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (upload != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s12, 0, 0, AppSpacing.s8),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined,
                          size: 16, color: AppColors.brand700),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Uploading ${upload!.$1}',
                                style: AppText.caption
                                    .copyWith(color: AppColors.body),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: AppSpacing.s4),
                            ClipRRect(
                              borderRadius: AppRadius.fullAll,
                              child: LinearProgressIndicator(
                                value: upload!.$2 <= 0 ? null : upload!.$2,
                                minHeight: 4,
                                backgroundColor: AppColors.sunken,
                                color: AppColors.brand600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach a CV',
                    onPressed: busy || outOfMessages ? null : onAttach,
                    icon: const Icon(Icons.attach_file_rounded),
                    color: AppColors.muted,
                    disabledColor: AppColors.subtle,
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      enabled: !outOfMessages,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 4000,
                      buildCounter: (_,
                              {required currentLength,
                              required isFocused,
                              maxLength}) =>
                          null,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => onChanged(),
                      style: AppText.body.copyWith(color: AppColors.title),
                      decoration: InputDecoration(
                        hintText: outOfMessages
                            ? 'No messages left for now'
                            : 'Ask Nijo…',
                        filled: true,
                        fillColor: AppColors.sunken,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s16, vertical: 12),
                        border: noBorder,
                        enabledBorder: noBorder,
                        focusedBorder: noBorder,
                        disabledBorder: noBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Material(
                    color: canSend || sending
                        ? AppColors.brand950
                        : AppColors.sunken,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: canSend ? onSend : null,
                      child: Tooltip(
                        message: 'Send',
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.surface),
                                  )
                                : Icon(Icons.arrow_upward_rounded,
                                    size: 22,
                                    color: canSend
                                        ? AppColors.surface
                                        : AppColors.subtle),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s12, AppSpacing.s4, 0, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(footer!,
                            style: AppText.micro.copyWith(
                                color: outOfMessages
                                    ? AppColors.errorText
                                    : AppColors.muted)),
                      ),
                      if (outOfMessages)
                        TextButton(
                          onPressed: () => context.push(PlansView.routePath),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.brand700,
                            minimumSize: const Size(0, 32),
                            textStyle: AppText.caption
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          child: const Text('See plans'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── History ────────────────────────────────────────────────────────────────

class _HistorySheet extends ConsumerWidget {
  final VoidCallback onNew;
  final ValueChanged<int> onOpen;
  const _HistorySheet({required this.onNew, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(assistantConversationsProvider);
    final activeId = ref.watch(assistantChatProvider).conversationId;
    final height = MediaQuery.sizeOf(context).height * 0.75;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height),
      child: AppSheet(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
        child: Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                      child: Text('Chat history', style: AppText.title)),
                  TextButton.icon(
                    onPressed: onNew,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New chat'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Flexible(
                child: switch (list) {
                  AsyncValue(:final value?) when value.isEmpty => const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.s32),
                      child: AppEmptyState(
                        icon: Icons.forum_outlined,
                        title: 'No chats yet',
                        message: 'Your conversations with Nijo show up here.',
                      ),
                    ),
                  AsyncValue(:final value?) => ListView.separated(
                      shrinkWrap: true,
                      itemCount: value.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.border),
                      itemBuilder: (_, i) => _HistoryRow(
                        chat: value[i],
                        active: value[i].id == activeId,
                        onOpen: () => onOpen(value[i].id),
                      ),
                    ),
                  AsyncValue(:final error?) when !list.isLoading => AppErrorState(
                      message: '$error',
                      onRetry: () =>
                          ref.invalidate(assistantConversationsProvider),
                    ),
                  _ => const Padding(
                      padding: EdgeInsets.all(AppSpacing.s32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryRow extends ConsumerWidget {
  final AssistantConversationSummary chat;
  final bool active;
  final VoidCallback onOpen;
  const _HistoryRow(
      {required this.chat, required this.active, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = chat.updatedAt;
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.s4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(chat.title,
                      style: AppText.label.copyWith(
                          color: active ? AppColors.brand950 : AppColors.title,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (at != null)
                    Text(_when(at),
                        style: AppText.caption.copyWith(color: AppColors.muted)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete chat',
              color: AppColors.muted,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              onPressed: () async {
                final ok = await confirmDestructive(
                  context,
                  title: 'Delete this chat?',
                  message: '"${chat.title}" will be removed from your history.',
                  action: 'Delete',
                );
                if (!ok) return;
                final error = await ref
                    .read(assistantChatProvider.notifier)
                    .delete(chat.id);
                if (error != null && context.mounted) {
                  context.showErrorSnackBar(error);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _when(DateTime at) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(at.year, at.month, at.day))
        .inDays;
    if (days == 0) {
      final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
      return 'Today, $h:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'AM' : 'PM'}';
    }
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    return formatDay(at.toIso8601String());
  }
}

// ── No access ──────────────────────────────────────────────────────────────

class _UpgradeBody extends StatelessWidget {
  final AssistantAccess access;
  const _UpgradeBody({required this.access});

  @override
  Widget build(BuildContext context) {
    final canUpgrade = access.canUpgrade;
    const points = [
      (Icons.search_rounded, 'Finds jobs that match your profile and explains the fit'),
      (Icons.send_rounded, 'Applies for you when you ask — every good match in one go'),
      (Icons.person_search_outlined, 'Checks your CV and profile for what is missing'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s32, AppSpacing.s16, AppSpacing.s24),
      children: [
        Center(
          child: NijoAvatar(
              size: 112,
              mood: canUpgrade ? NijoMood.happy : NijoMood.empathetic),
        ),
        const SizedBox(height: AppSpacing.s16),
        Text(canUpgrade ? 'Meet Nijo' : 'Nijo is resting',
            textAlign: TextAlign.center, style: AppText.headline),
        const SizedBox(height: AppSpacing.s8),
        Text(
          access.message.isNotEmpty
              ? access.message
              : canUpgrade
                  ? 'Your job search helper, included in paid plans.'
                  : "Nijo isn't available right now. Please check back later.",
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.body),
        ),
        if (canUpgrade) ...[
          const SizedBox(height: AppSpacing.s24),
          AppCard(
            child: Column(
              children: [
                for (final (i, p) in points.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.s12),
                  Row(
                    children: [
                      AppIconTile(p.$1, size: 36),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Text(p.$2,
                            style: AppText.label.copyWith(color: AppColors.title)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          FilledButton(
            onPressed: () => context.push(PlansView.routePath),
            child: const Text('See plans'),
          ),
        ],
      ],
    );
  }
}
