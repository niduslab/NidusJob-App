import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/services/voice/voice_typing.dart';
import 'package:nidusjob_mobile/src/widgets/voice_input.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_cards.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/interview_day_card.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_guide.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_tools.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_hero.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_commands.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_welcome_parts.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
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

  /// Voice typing into the box (the mic key). Nijo listens while it's on.
  late final VoiceTyping _voice = VoiceTyping(
    onText: (text) {
      _draft.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      if (mounted) setState(() {});
    },
  );
  bool _voiceWasOn = false;

  /// A message to scroll to and highlight (from search or a pin).
  int? _focusMessageId;
  final _focusKey = GlobalKey();
  int? _highlightId;
  Timer? _highlightTimer;

  /// Whether Nijo already chose what opens first (held jobs' chat, else
  /// today's brief). Skipped when the user came for a chat or a question.
  late bool _firstOpenChecked =
      widget.conversationId != null || (widget.ask?.isNotEmpty ?? false);

  /// Like the web: jobs Autopilot holds for answers open first, else
  /// today's daily brief (once — it then counts as seen). Only on a fresh,
  /// untouched chat.
  Future<void> _openFirst(BriefState? brief, HeldJobsSummary? held) async {
    final latest = brief?.latest;
    final seen = await ref.read(briefSeenProvider.notifier).saved();
    if (!mounted) return;
    final chat = ref.read(assistantChatProvider);
    if (!chat.isNew || chat.sending || _draft.text.trim().isNotEmpty) return;
    final notifier = ref.read(assistantChatProvider.notifier);
    if (held != null && held.count > 0 && held.conversationId != null) {
      notifier.open(held.conversationId!);
    } else if (latest != null && latest.today && latest.messageId > seen) {
      notifier.open(latest.conversationId);
    } else if (!await nijoGuideSeen()) {
      // First time here: "How to use Nijo" opens by itself (once).
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted && ref.read(assistantChatProvider).isNew) _openGuide();
    }
  }

  void _openGuide() => showNijoGuide(context, onTry: _tryFromGuide);

  /// The guide's "Try it": the example goes in the box (never sent on its own).
  void _tryFromGuide(String text) {
    _draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focus.requestFocus();
    setState(() {});
  }

  // Rebuild only when listening starts/stops (not on every level change).
  void _onVoice() {
    if (_voice.listening != _voiceWasOn && mounted) {
      setState(() => _voiceWasOn = _voice.listening);
    }
  }

  @override
  void initState() {
    super.initState();
    _voice
      ..addListener(_onVoice)
      ..loadLang();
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
    _voice
      ..removeListener(_onVoice)
      ..dispose();
    _highlightTimer?.cancel();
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
    if (_voice.listening) _voice.stop();
    _draft.clear();
    setState(() {});
    _send(text);
  }

  void _newChat() {
    ref.read(assistantChatProvider.notifier).newChat();
    if (_voice.listening) _voice.stop();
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
        onOpen: (id, [messageId]) {
          Navigator.pop(context);
          _openChat(id, messageId: messageId);
        },
      ),
    );
  }

  /// Opens a chat; with [messageId] (a search hit or a pin), scrolls to that
  /// message and highlights it, like the web.
  void _openChat(int id, {int? messageId}) {
    _focusMessageId = messageId;
    final chat = ref.read(assistantChatProvider);
    if (chat.conversationId == id && !chat.loading) {
      if (messageId != null) _toFocus();
      return;
    }
    ref.read(assistantChatProvider.notifier).open(id);
  }

  /// "Edit and send again": the last question goes back in the box.
  void _editLast(String text) {
    _draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
    _focus.requestFocus();
  }

  // ── Scrolling ────────────────────────────────────────────────────────────

  /// Scrolls to [_focusMessageId]. Off-screen rows aren't built yet, so it
  /// jumps near the row first, then lines it up once it exists.
  void _toFocus() {
    final target = _focusMessageId;
    _focusMessageId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final messages = ref.read(assistantChatProvider).messages;
      final index = messages.indexWhere((m) => m.id == target);
      if (!mounted || target == null || index < 0) {
        _toBottom(animate: false);
        return;
      }
      setState(() => _highlightId = target);
      for (var attempt = 0; attempt < 6 && mounted; attempt++) {
        final ctx = _focusKey.currentContext;
        if (ctx != null) {
          if (!ctx.mounted) return;
          await Scrollable.ensureVisible(
            ctx,
            alignment: 0.3,
            duration: AppMotion.base,
            curve: AppMotion.enter,
          );
          break;
        }
        if (!_scroll.hasClients) break;
        final max = _scroll.position.maxScrollExtent;
        _scroll.jumpTo(max * index / messages.length.clamp(1, 1 << 30));
        await WidgetsBinding.instance.endOfFrame;
      }
      _highlightTimer?.cancel();
      _highlightTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _highlightId = null);
      });
    });
  }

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
        _focusMessageId != null ? _toFocus() : _toBottom(animate: false);
      } else if (next.pending?.error != null && prev.pending?.error == null) {
        _toBottom();
      } else if (next.pending != null &&
          (next.pending!.liveText.length != (prev.pending?.liveText.length ?? 0) ||
              next.pending!.steps.length != (prev.pending?.steps.length ?? 0))) {
        // Live answer growing: follow it while the reader is at the bottom.
        if (_scroll.hasClients &&
            _scroll.position.maxScrollExtent - _scroll.position.pixels < 120) {
          _toBottom(animate: false);
        }
      }
    });

    final access = ref.watch(assistantAccessProvider);
    final chat = ref.watch(assistantChatProvider);
    final data = access.value;

    // Today's brief (and held jobs) decide what opens first.
    if (data?.allowed == true) {
      final brief = ref.watch(briefProvider);
      final held = ref.watch(heldJobsProvider);
      if (!_firstOpenChecked && !brief.isLoading && !held.isLoading) {
        _firstOpenChecked = true;
        final b = brief.value, h = held.value;
        WidgetsBinding.instance.addPostFrameCallback((_) => _openFirst(b, h));
      }
    }
    // Opening the brief's chat (by itself, from history or a notification)
    // marks that brief seen.
    ref.listen<int?>(assistantChatProvider.select((c) => c.conversationId), (
      _,
      id,
    ) {
      final latest = ref.read(briefProvider).value?.latest;
      if (latest != null && id == latest.conversationId) {
        ref.read(briefSeenProvider.notifier).markSeen(latest.messageId);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _NijoAppBar(
        mood: _headerMood(chat),
        thinking: chat.sending,
        writing: chat.sending && (chat.pending?.liveText.isNotEmpty ?? false),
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
            NijoMenuButton(
                autopilot: data!.autoApplyAvailable, onTry: _tryFromGuide),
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
    if (_voice.listening || _draft.text.trim().isNotEmpty) {
      return NijoMood.listening;
    }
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
        listening: _voice.listening || _draft.text.trim().isNotEmpty,
        onPick: _send,
        onOpenGuide: _openGuide,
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
            hero: showWelcome,
            outOfMessages: access.outOfMessages,
            onChanged: () => setState(() {}),
            onSend: _sendDraft,
            onAttach: _attachCv,
            voice: _voice,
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
            _Focusable(
              focusKey: m.id == _highlightId ? _focusKey : null,
              highlighted: m.id == _highlightId,
              child: _UserMessage(
                key: i == lastUser && pending == null ? _lastQuestionKey : null,
                text: m.content,
                attachment: m.attachment?.name,
                onEdit: i == lastUser && pending == null && !chat.sending
                    ? () => _editLast(m.content)
                    : null,
              ),
            )
          else
            _Focusable(
              focusKey: m.id == _highlightId ? _focusKey : null,
              highlighted: m.id == _highlightId,
              child: _Answer(
                message: m,
                mood: moodForAnswer(m, _questionBefore(messages, i)),
                live: identical(m, last) && pending == null,
                thread: messages,
                sending: chat.sending,
                onSend: _send,
                followUps: identical(m, last) && pending == null
                    ? followUpsFor(m.cards)
                    : const [],
                askAgainText:
                    identical(m, last) && !m.isError && pending == null
                    ? _questionBefore(messages, i)
                    : null,
                retryText: identical(m, last) && m.isError && i > 0
                    ? messages
                          .sublist(0, i)
                          .lastWhere(
                            (x) => x.isUser,
                            orElse: () => const AssistantMessage(
                              id: 0,
                              role: 'user',
                              content: '',
                            ),
                          )
                          .content
                    : null,
              ),
            ),
        if (pending != null) ...[
          _UserMessage(
            text: pending.text,
            attachment: pending.attachmentName,
          ),
          if (pending.error == null && pending.isLive)
            _LiveAnswer(turn: pending)
          else if (pending.error == null)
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

  /// The live answer's words are coming in.
  final bool writing;

  /// The open chat's title (null for a new chat); tapping opens the list.
  final String? chatTitle;
  final VoidCallback onTitleTap;
  final List<Widget> actions;
  const _NijoAppBar({
    required this.mood,
    required this.thinking,
    this.writing = false,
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
                        writing
                            ? 'Writing…'
                            : thinking
                                ? 'Thinking…'
                                : 'Online · ready to help',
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

class _Welcome extends StatelessWidget {
  final AssistantAccess access;
  final String name;
  final bool listening;
  final ValueChanged<String> onPick;
  final VoidCallback onOpenGuide;
  const _Welcome({
    required this.access,
    required this.name,
    required this.listening,
    required this.onPick,
    required this.onOpenGuide,
  });

  @override
  Widget build(BuildContext context) {
    final greeting = greetingFor(DateTime.now());
    return Stack(
      children: [
        // Soft mint glow behind it all (web aurora).
        const Positioned.fill(child: WelcomeGlow()),
        ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s24, AppSpacing.s16, AppSpacing.s24),
          children: [
            // Nijo on his podium (drops in, says hello).
            Center(
              child: NijoHero(size: 104, name: name, listening: listening),
            ),
            const SizedBox(height: AppSpacing.s16),
            const Center(child: _HereToHelpPill()),
            const SizedBox(height: AppSpacing.s12),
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
            const SizedBox(height: AppSpacing.s8),
            // "I can <rolling phrase>".
            const CapabilitiesLine(),
            const SizedBox(height: AppSpacing.s16),
            WelcomeStatusChips(access: access),
            InterviewDayCard(onPrepare: onPick),
            const SizedBox(height: AppSpacing.s24),
            IdeaTiles(
              minMatch: access.autoApplyMinMatch,
              disabled: access.outOfMessages,
              onPick: onPick,
            ),
            const SizedBox(height: AppSpacing.s8),
            Center(
              child: TextButton.icon(
                onPressed: onOpenGuide,
                icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                label: const Text('New to Nijo? Watch the 1-minute guide'),
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            const WelcomeTips(),
          ],
        ),
      ],
    );
  }
}

// ── Messages ───────────────────────────────────────────────────────────────

class _UserMessage extends StatelessWidget {
  final String text;
  final String? attachment;

  /// Set on the last question: puts it back in the box to change and send.
  final VoidCallback? onEdit;
  const _UserMessage({
    super.key,
    required this.text,
    this.attachment,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s8,
        bottom: AppSpacing.s16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (onEdit != null)
            IconButton(
              tooltip: 'Edit and send again',
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.muted,
              ),
            ),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.74,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.brand950,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                    child: SelectableText(
                      text,
                      style: AppText.body.copyWith(color: AppColors.surface),
                    ),
                  ),
                  if (attachment != null) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _AttachmentChip(name: attachment!),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          const _UserAvatar(),
        ],
      ),
    );
  }
}

/// A thread row that can be scrolled to and briefly lit (search / pins).
/// The user's photo next to their messages; their initials without one
/// (or when it won't load). Web: MessageThread's UserAvatar.
class _UserAvatar extends ConsumerWidget {
  const _UserAvatar();

  static const _size = 28.0;

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w.characters.first.toUpperCase());
    return letters.isEmpty ? 'U' : letters.join();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(authProvider.select((a) => a.value?.name ?? ''));
    final photo =
        ref.watch(profileProvider.select((p) => p.value?.profileImage));
    final initials = Center(
      child: Text(_initials(name),
          style: AppText.micro.copyWith(
              color: AppColors.brand950, fontWeight: FontWeight.w700)),
    );
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: AppColors.brand50,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: ClipOval(
          child: photo == null || photo.isEmpty
              ? initials
              : Image.network(
                  photo,
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                  cacheWidth: 96,
                  errorBuilder: (_, _, _) => initials,
                ),
        ),
      ),
    );
  }
}

class _Focusable extends StatelessWidget {
  final GlobalKey? focusKey;
  final bool highlighted;
  final Widget child;
  const _Focusable({
    required this.focusKey,
    required this.highlighted,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      key: focusKey,
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.warningSoft.withValues(alpha: 0.7)
            : Colors.transparent,
        borderRadius: AppRadius.mdAll,
      ),
      child: child,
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
  final String? askAgainText;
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
    this.askAgainText,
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
            askAgainText: askAgainText,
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
/// "What I did", Copy, Ask again, Pin, 👍 / 👎 and Try again on an error.
class _AnswerFooter extends ConsumerStatefulWidget {
  final AssistantMessage message;
  final String? askAgainText;
  final String? retryText;
  final bool sending;
  final ValueChanged<String> onSend;
  const _AnswerFooter({
    required this.message,
    this.askAgainText,
    required this.retryText,
    required this.sending,
    required this.onSend,
  });

  @override
  ConsumerState<_AnswerFooter> createState() => _AnswerFooterState();
}

class _AnswerFooterState extends ConsumerState<_AnswerFooter> {
  bool _open = false;

  AssistantChatNotifier get _chat => ref.read(assistantChatProvider.notifier);

  Future<void> _thumb(String which) async {
    final m = widget.message;
    if (m.feedback == which) {
      // Tap again to take it back.
      final error = await _chat.rate(m.id, null);
      if (error != null && mounted) context.showErrorSnackBar(error);
      return;
    }
    final error = await _chat.rate(m.id, which);
    if (!mounted) return;
    if (error != null) {
      context.showErrorSnackBar(error);
      return;
    }
    if (which == 'up') {
      context.showSuccessSnackBar('Thanks — glad it helped.');
      return;
    }
    final why = await showFeedbackSheet(context);
    if (why == null || !mounted) return;
    if (why.reason.isEmpty && why.note.trim().isEmpty) return;
    final e2 = await _chat.rate(m.id, 'down', reason: why.reason, note: why.note);
    if (!mounted) return;
    e2 != null
        ? context.showErrorSnackBar(e2)
        : context.showSuccessSnackBar('Thanks — that helps make Nijo better.');
  }

  Future<void> _pin() async {
    final pinned = !widget.message.pinned;
    final error = await _chat.togglePin(widget.message.id);
    if (!mounted) return;
    error != null
        ? context.showErrorSnackBar(error)
        : context.showInfoSnackBar(pinned
            ? 'Pinned — find it in Chat history.'
            : 'Unpinned.');
  }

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
        // "What I did" on its own line so the action icons fit one row.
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
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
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
            if (widget.askAgainText != null && widget.askAgainText!.isNotEmpty)
              IconButton(
                tooltip: 'Ask again (a new answer)',
                iconSize: 18,
                color: AppColors.muted,
                onPressed: widget.sending
                    ? null
                    : () => widget.onSend(widget.askAgainText!),
                icon: const Icon(Icons.autorenew_rounded),
              ),
            if (!widget.message.isError && widget.message.id > 0) ...[
              IconButton(
                tooltip: widget.message.pinned ? 'Unpin this answer' : 'Pin this answer',
                iconSize: 18,
                color: widget.message.pinned ? AppColors.brand700 : AppColors.muted,
                onPressed: _pin,
                icon: Icon(widget.message.pinned
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined),
              ),
              IconButton(
                tooltip: 'Helpful',
                iconSize: 18,
                color: widget.message.feedback == 'up'
                    ? AppColors.brand700
                    : AppColors.muted,
                onPressed: () => _thumb('up'),
                icon: Icon(widget.message.feedback == 'up'
                    ? Icons.thumb_up_alt_rounded
                    : Icons.thumb_up_alt_outlined),
              ),
              IconButton(
                tooltip: 'Not helpful',
                iconSize: 18,
                color: widget.message.feedback == 'down'
                    ? AppColors.errorText
                    : AppColors.muted,
                onPressed: () => _thumb('down'),
                icon: Icon(widget.message.feedback == 'down'
                    ? Icons.thumb_down_alt_rounded
                    : Icons.thumb_down_alt_outlined),
              ),
            ],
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
      ],
    );
  }
}

/// While a reply is on its way: the step Nijo is probably on.
/// Nijo's answer while it is being made: each tool as it starts and
/// finishes, then the answer's words as they are written (web LiveAnswer).
class _LiveAnswer extends StatelessWidget {
  final PendingTurn turn;
  const _LiveAnswer({required this.turn});

  @override
  Widget build(BuildContext context) {
    final writing = turn.liveText.isNotEmpty;
    final working = turn.steps.any((s) => !s.done);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: Semantics(
        liveRegion: true,
        label: 'Nijo is answering',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                NijoAvatar(
                    size: 32,
                    mood: writing ? NijoMood.happy : NijoMood.thinking),
                const SizedBox(width: AppSpacing.s8),
                Text('Nijo',
                    style: AppText.label.copyWith(
                        color: AppColors.title, fontWeight: FontWeight.w600)),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  writing
                      ? 'writing…'
                      : working
                          ? 'working…'
                          : 'thinking…',
                  style: AppText.caption.copyWith(color: AppColors.brand700),
                ),
              ],
            ),
            if (turn.steps.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s8),
              for (final s in turn.steps)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: s.done
                            ? Icon(
                                s.ok
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                size: 18,
                                color: s.ok ? AppColors.success : AppColors.error,
                              )
                            : const Padding(
                                padding: EdgeInsets.all(2),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.brand600),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          s.label,
                          style: AppText.label.copyWith(
                            color: s.done ? AppColors.body : AppColors.title,
                            fontWeight: s.done ? FontWeight.w500 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (writing) ...[
              const SizedBox(height: AppSpacing.s8),
              AssistantRichText(turn.liveText),
              const SizedBox(height: AppSpacing.s4),
              const _Caret(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Blinking bar under words still being written (still under reduce motion).
class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: FadeTransition(
          opacity: Tween(begin: 0.2, end: 1.0).animate(_c),
          child: Container(width: 8, height: 14, color: AppColors.brand600),
        ),
      );
}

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

/// The welcome box's hint: types each example out, holds it, deletes it,
/// moves to the next (web: useTypewriter). With animations off the
/// examples simply rotate.
class _TypewriterHint extends StatefulWidget {
  const _TypewriterHint();

  static const phrases = [
    'Find remote React jobs in Dhaka…',
    'Type / to see everything I can do…',
    'Apply to the jobs that match me…',
    "What's missing from my profile?",
  ];

  @override
  State<_TypewriterHint> createState() => _TypewriterHintState();
}

class _TypewriterHintState extends State<_TypewriterHint> {
  static const _phrases = _TypewriterHint.phrases;
  Timer? _timer;
  int _phrase = 0;
  int _chars = 0;
  bool _deleting = false;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (_timer != null && still == _still) return;
    _still = still;
    _timer?.cancel();
    if (still) {
      _chars = _phrases[_phrase].length;
      _timer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
        if (!mounted) return;
        setState(() {
          _phrase = (_phrase + 1) % _phrases.length;
          _chars = _phrases[_phrase].length;
        });
      });
    } else {
      _chars = 0;
      _timer = Timer(const Duration(milliseconds: 500), _tick);
    }
  }

  void _tick() {
    if (!mounted) return;
    final full = _phrases[_phrase].length;
    var ms = 45;
    if (!_deleting) {
      _chars++;
      if (_chars >= full) {
        _deleting = true;
        ms = 1800;
      }
    } else {
      _chars--;
      ms = 22;
      if (_chars <= 0) {
        _deleting = false;
        _phrase = (_phrase + 1) % _phrases.length;
        ms = 350;
      }
    }
    setState(() {});
    _timer = Timer(Duration(milliseconds: ms), _tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = _phrases[_phrase];
    return Semantics(
      label: 'Ask Nijo, for example: $full',
      excludeSemantics: true,
      child: Text(
        full.substring(0, _chars.clamp(0, full.length)),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.body.copyWith(color: AppColors.subtle),
      ),
    );
  }
}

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

  /// Voice typing (the mic key and the "Listening…" bar).
  final VoiceTyping voice;

  /// Welcome screen: the box on its own row and labelled Attach CV /
  /// Commands buttons under it (web hero composer).
  final bool hero;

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
    required this.voice,
    this.hero = false,
  });

  bool get _slashOpen {
    final t = controller.text;
    return t.startsWith('/') && !RegExp(r'\s').hasMatch(t);
  }

  void _setText(String text) {
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged();
    focusNode.requestFocus();
  }

  /// Commands button: opens (or closes) the "/" menu.
  void _toggleCommands() => _setText(_slashOpen ? '' : '/');

  @override
  Widget build(BuildContext context) {
    final busy = sending || upload != null;
    const noBorder = OutlineInputBorder(
      borderRadius: AppRadius.lgAll,
      borderSide: BorderSide.none,
    );
    final slash = busy || outOfMessages ? null : matchSlash(controller.text);
    // While the "/" menu is open, pick a command instead of sending "/…".
    final canSend = !busy &&
        !outOfMessages &&
        slash == null &&
        controller.text.trim().isNotEmpty;
    final Widget field = TextField(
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
        // Typing takes over from the mic.
        onChanged: (_) {
          if (voice.listening) voice.stop();
          onChanged();
        },
        style: AppText.body.copyWith(color: AppColors.title),
        decoration: InputDecoration(
          // Welcome screen: example requests type themselves out.
          hint: hero && !outOfMessages ? const _TypewriterHint() : null,
          hintText: outOfMessages
              ? 'No messages left for now'
              : hero
                  ? null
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
      );
    final Widget send = Material(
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
    );
    final Widget mic = VoiceMicButton(
      voice: voice,
      enabled: !busy && !outOfMessages,
      onStart: () => voice.start(controller.text),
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
              if (slash != null)
                SlashMenu(commands: slash, onPick: (c) => _setText(c.text)),
              VoiceStatusBar(
                voice: voice,
                hasText: controller.text.trim().isNotEmpty,
              ),
              if (hero) ...[
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.s8),
                  child: field,
                ),
                const SizedBox(height: AppSpacing.s8),
                Row(
                  children: [
                    const SizedBox(width: AppSpacing.s8),
                    // Keys shrink (labels cut with …) on narrow phones or
                    // large text; the send button never moves.
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: _ComposerKey(
                              icon: const Icon(Icons.attach_file_rounded,
                                  size: 16),
                              label: 'Attach CV',
                              onTap: busy || outOfMessages ? null : onAttach,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Flexible(
                            child: _ComposerKey(
                              icon: const SlashKeycap(),
                              label: 'Commands',
                              semantics:
                                  'Show everything Nijo can do (or type /)',
                              onTap: busy || outOfMessages
                                  ? null
                                  : _toggleCommands,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    mic,
                    const SizedBox(width: AppSpacing.s8),
                    send,
                  ],
                ),
              ] else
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
                    Expanded(child: field),
                    const SizedBox(width: AppSpacing.s8),
                    mic,
                    const SizedBox(width: AppSpacing.s4),
                    send,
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
                      if (outOfMessages && paymentsEnabled)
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

/// Chat history: search what was said (2+ letters), pinned answers, and
/// every chat (open / delete).
class _HistorySheet extends ConsumerStatefulWidget {
  final VoidCallback onNew;

  /// A chat id, plus the message to jump to for a search hit or a pin.
  final void Function(int id, [int? messageId]) onOpen;
  const _HistorySheet({required this.onNew, required this.onOpen});

  @override
  ConsumerState<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends ConsumerState<_HistorySheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  String _searchFor = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onType(String v) {
    setState(() {}); // clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _searchFor = v.trim());
    });
  }

  Widget _label(String title, IconData icon) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s4),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: AppSpacing.s4),
            Text(title.toUpperCase(),
                style: AppText.micro.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4)),
          ],
        ),
      );

  Widget _refs(String title, IconData icon, List<AssistantMessageRef> refs) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(title, icon),
          for (final r in refs)
            InkWell(
              onTap: () => widget.onOpen(r.conversationId, r.messageId),
              borderRadius: AppRadius.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s4, vertical: AppSpacing.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.snippet,
                        style: AppText.label.copyWith(color: AppColors.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    Text(
                      [
                        r.title,
                        if (r.at != null) formatDay(r.at!.toIso8601String()),
                      ].join(' · '),
                      style: AppText.caption.copyWith(color: AppColors.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(assistantConversationsProvider);
    final activeId = ref.watch(assistantChatProvider).conversationId;
    final searching = _searchFor.length >= 2;
    final hits = searching ? ref.watch(assistantSearchProvider(_searchFor)) : null;
    final pins = searching ? null : ref.watch(assistantPinsProvider).value;
    final height = MediaQuery.sizeOf(context).height * 0.8;

    final Widget body;
    if (hits != null) {
      body = switch (hits) {
        AsyncValue(:final value?) when value.isEmpty => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
            child: Text('Nothing found in what was said.',
                textAlign: TextAlign.center,
                style: AppText.label.copyWith(color: AppColors.muted)),
          ),
        AsyncValue(:final value?) =>
          _refs('In your chats', Icons.search_rounded, value),
        AsyncValue(:final error?) when !hits.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.invalidate(assistantSearchProvider(_searchFor)),
          ),
        _ => const Padding(
            padding: EdgeInsets.all(AppSpacing.s24),
            child: Center(child: CircularProgressIndicator()),
          ),
      };
    } else {
      final hasPins = pins != null && pins.isNotEmpty;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPins) _refs('Pinned answers', Icons.push_pin_outlined, pins),
          switch (list) {
            AsyncValue(:final value?) when value.isEmpty => const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.s32),
                child: AppEmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No chats yet',
                  message: 'Your conversations with Nijo show up here.',
                ),
              ),
            AsyncValue(:final value?) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasPins) _label('Chats', Icons.forum_outlined),
                  for (final (i, c) in value.indexed) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.border),
                    _HistoryRow(
                      chat: c,
                      active: c.id == activeId,
                      onOpen: () => widget.onOpen(c.id),
                    ),
                  ],
                ],
              ),
            AsyncValue(:final error?) when !list.isLoading => AppErrorState(
                message: '$error',
                onRetry: () => ref.invalidate(assistantConversationsProvider),
              ),
            _ => const Padding(
                padding: EdgeInsets.all(AppSpacing.s32),
                child: Center(child: CircularProgressIndicator()),
              ),
          },
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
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
                      onPressed: widget.onNew,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New chat'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                TextField(
                  controller: _query,
                  onChanged: _onType,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search chats and messages',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _query.clear();
                              setState(() => _searchFor = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Flexible(child: SingleChildScrollView(child: body)),
              ],
            ),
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
                  ? (paymentsEnabled
                      ? 'Your job search helper, included in paid plans.'
                      : 'Your job search helper.')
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
          if (paymentsEnabled)
            FilledButton(
              onPressed: () => context.push(PlansView.routePath),
              child: const Text('See plans'),
            ),
        ],
      ],
    );
  }
}

/// "Nijo · here to help with your job search" + NEW (web welcome pill).
class _HereToHelpPill extends StatelessWidget {
  const _HereToHelpPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.fullAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 13, color: AppColors.brand950),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Nijo · here to help with your job search',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: AppColors.brand950,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: const BoxDecoration(
              color: AppColors.brand100,
              borderRadius: AppRadius.fullAll,
            ),
            child: Text(
              'NEW',
              style: AppText.micro.copyWith(
                color: AppColors.brand950,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled key in the welcome message box (web Attach CV / Commands).
class _ComposerKey extends StatelessWidget {
  final Widget icon;
  final String label;
  final String? semantics;
  final VoidCallback? onTap;

  const _ComposerKey({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semantics,
  });

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: semantics ?? label,
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.45,
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconTheme(
                      data: const IconThemeData(color: AppColors.brand950),
                      child: icon,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: AppColors.brand950,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
