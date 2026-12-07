import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:shared_preferences/shared_preferences.dart';

// "How to use Nijo": a short slideshow, one step per slide, in English or
// Bangla (web: NijoGuide). It plays by itself; swiping, the dots or
// Back / Next move it, and "Try it" puts an example in the chat box.

const _langKey = 'nj-guide-lang';
const _seenKey = 'nj-guide-seen-v1';

/// Whether the guide has been opened before (it opens by itself once).
Future<bool> nijoGuideSeen() async {
  try {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_seenKey) ?? false;
  } catch (_) {
    return true; // Can't tell — don't pop it up.
  }
}

/// Opens the guide. [onTry] gets a slide's example (the guide closes first);
/// the example goes in the chat box and is never sent on its own.
Future<void> showNijoGuide(BuildContext context,
    {ValueChanged<String>? onTry}) async {
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NijoGuide(),
  );
  if (picked != null) onTry?.call(picked);
}

enum _Lang { en, bn }

typedef _Text2 = ({String en, String bn});

String _t(_Text2 s, _Lang l) => l == _Lang.bn ? s.bn : s.en;

class _Slide {
  final _Text2 title;
  final _Text2 body;
  final _Text2? example;
  final IconData icon;
  const _Slide(this.icon, this.title, this.body, [this.example]);
}

const _slides = <_Slide>[
  _Slide(
    Icons.waving_hand_outlined,
    (en: 'Meet Nijo, your job-search helper', bn: 'নিজোর সাথে পরিচিত হোন — আপনার চাকরি খোঁজার সাহায্যকারী'),
    (
      en: 'Talk to Nijo like a friend, in English or Bangla. He finds jobs, applies for you and keeps track of everything.',
      bn: 'বন্ধুর মতো কথা বলুন — বাংলায় বা ইংরেজিতে। নিজো চাকরি খুঁজে দেয়, আপনার হয়ে আবেদন করে আর সবকিছুর খোঁজ রাখে।',
    ),
  ),
  _Slide(
    Icons.chat_bubble_outline_rounded,
    (en: 'Ask in your own words', bn: 'নিজের ভাষায় জিজ্ঞেস করুন'),
    (
      en: "Type what you need in the box at the bottom and send it. No special words — write it the way you'd say it.",
      bn: 'নিচের বক্সে যা দরকার লিখুন, তারপর পাঠিয়ে দিন। কোনো বিশেষ শব্দ লাগবে না — যেভাবে বলেন সেভাবেই লিখুন।',
    ),
    (en: 'Find remote React jobs in Dhaka', bn: 'ঢাকায় রিমোট React চাকরি খুঁজে দাও'),
  ),
  _Slide(
    Icons.work_outline_rounded,
    (en: 'See jobs that fit you', bn: 'আপনার জন্য মানানসই চাকরি দেখুন'),
    (
      en: 'Every job shows a match %: how well it fits your profile. The higher, the better your chances.',
      bn: 'প্রতিটি চাকরিতে একটি ম্যাচ % থাকে — আপনার প্রোফাইলের সাথে কতটা মেলে। যত বেশি, তত ভালো সুযোগ।',
    ),
    (en: 'Find jobs that match me', bn: 'আমার সাথে মেলে এমন চাকরি দেখাও'),
  ),
  _Slide(
    Icons.send_outlined,
    (en: 'Apply with one tap', bn: 'এক ট্যাপে আবেদন করুন'),
    (
      en: 'Tap Apply on a job, or say “apply to the first two”. Nijo sends your CV — and a cover letter if you want one.',
      bn: 'চাকরির কার্ডে Apply চাপুন, অথবা বলুন “প্রথম দুটিতে আবেদন করো”। নিজো আপনার সিভি পাঠাবে — চাইলে কভার লেটারও।',
    ),
    (en: 'Apply to the jobs that match me', bn: 'আমার সাথে মেলে এমন চাকরিতে আবেদন করো'),
  ),
  _Slide(
    Icons.rocket_launch_outlined,
    (en: 'Autopilot keeps applying for you', bn: 'অটোপাইলট আপনার হয়ে আবেদন চালিয়ে যায়'),
    (
      en: "Nijo applies to new matching jobs every day. First you see every setting, tick “I've checked” and press Turn on — nothing starts without you.",
      bn: 'নিজো প্রতিদিন নতুন মানানসই চাকরিতে আবেদন করে। আগে আপনি সব সেটিং দেখবেন, “দেখে নিয়েছি” টিক দেবেন, তারপর চালু করবেন — আপনাকে ছাড়া কিছুই শুরু হয় না।',
    ),
    (en: 'Keep applying to new jobs that match me', bn: 'নতুন মানানসই চাকরিতে আবেদন চালিয়ে যাও'),
  ),
  _Slide(
    Icons.quiz_outlined,
    (en: "Answer the employer's questions", bn: 'নিয়োগকর্তার প্রশ্নের উত্তর দিন'),
    (
      en: 'Some jobs ask questions. Nijo keeps those jobs waiting for your answers — he never makes answers up.',
      bn: 'কিছু চাকরিতে প্রশ্ন থাকে। নিজো সেই চাকরিগুলো আপনার উত্তরের জন্য রেখে দেয় — নিজে কখনো উত্তর বানায় না।',
    ),
    (en: 'Which jobs are waiting for my answers?', bn: 'কোন চাকরিগুলো আমার উত্তরের অপেক্ষায়?'),
  ),
  _Slide(
    Icons.bookmarks_outlined,
    (en: 'Nijo remembers what matters', bn: 'জরুরি কথা নিজো মনে রাখে'),
    (
      en: 'Say it once — “only remote jobs”, “never apply to X” — and Nijo remembers it in every chat. See or delete it in ⋮ › What Nijo remembers.',
      bn: 'একবার বলুন — “শুধু রিমোট চাকরি”, “X-এ কখনো আবেদন করবে না” — নিজো প্রতিটি চ্যাটে মনে রাখবে। ⋮ › What Nijo remembers-এ দেখতে বা মুছতে পারবেন।',
    ),
    (en: 'Remember: I only want remote jobs', bn: 'মনে রাখো: আমি শুধু রিমোট চাকরি চাই'),
  ),
  _Slide(
    Icons.mic_none_rounded,
    (en: 'Speak instead of typing', bn: 'টাইপ না করে কথা বলুন'),
    (
      en: 'Tap the microphone next to the send button, speak in English or Bangla, then send what you said.',
      bn: 'পাঠানোর বোতামের পাশে মাইক্রোফোনে ট্যাপ করুন, বাংলায় বা ইংরেজিতে বলুন, তারপর পাঠিয়ে দিন।',
    ),
  ),
  _Slide(
    Icons.record_voice_over_outlined,
    (en: 'Get ready for interviews', bn: 'ইন্টারভিউয়ের প্রস্তুতি নিন'),
    (
      en: 'Practise out loud: Nijo asks real interview questions, rates your answer out of 10 and shows you a stronger one.',
      bn: 'জোরে জোরে অনুশীলন করুন: নিজো ইন্টারভিউয়ের প্রশ্ন করে, আপনার উত্তরকে ১০-এর মধ্যে নম্বর দেয় আর আরও ভালো উত্তর দেখায়।',
    ),
    (en: "Let's do a mock interview", bn: 'চলো একটা মক ইন্টারভিউ করি'),
  ),
  _Slide(
    Icons.wb_sunny_outlined,
    (en: 'Your news every morning', bn: 'প্রতিদিন সকালের খবর'),
    (
      en: "Each morning Nijo writes you a short brief: new jobs for you, replies from employers and today's interviews.",
      bn: 'প্রতিদিন সকালে নিজো একটি ছোট খবর পাঠায়: আপনার জন্য নতুন চাকরি, নিয়োগকর্তার উত্তর আর আজকের ইন্টারভিউ।',
    ),
    (en: "What's new for me?", bn: 'আমার জন্য নতুন কী আছে?'),
  ),
  _Slide(
    Icons.verified_user_outlined,
    (en: "You're always in control", bn: 'নিয়ন্ত্রণ সবসময় আপনার হাতে'),
    (
      en: "Anything important waits for your Confirm. Everything Nijo did is listed under ⋮ › Nijo's activity, and you can stop autopilot any time.",
      bn: "গুরুত্বপূর্ণ সব কাজ আপনার Confirm-এর অপেক্ষায় থাকে। নিজো যা করেছে সব ⋮ › Nijo's activity-তে দেখা যায়, আর অটোপাইলট যেকোনো সময় থামাতে পারেন।",
    ),
  ),
];

const _ui = (
  title: (en: 'How to use Nijo', bn: 'নিজো কীভাবে ব্যবহার করবেন'),
  step: (en: 'Step', bn: 'ধাপ'),
  tryIt: (en: 'Try it', bn: 'চেষ্টা করুন'),
  next: (en: 'Next', bn: 'পরের'),
  back: (en: 'Back', bn: 'আগের'),
  start: (en: 'Start chatting', bn: 'চ্যাট শুরু করুন'),
  play: (en: 'Play', bn: 'চালান'),
  pause: (en: 'Pause', bn: 'থামান'),
  close: (en: 'Close the guide', bn: 'গাইড বন্ধ করুন'),
  typesIn: (en: 'Nijo types this in for you:', bn: 'নিজো আপনার জন্য লিখে দেবে:'),
);

class _NijoGuide extends StatefulWidget {
  const _NijoGuide();

  @override
  State<_NijoGuide> createState() => _NijoGuideState();
}

class _NijoGuideState extends State<_NijoGuide> {
  /// How long each slide stays when it plays by itself.
  static const _slideTime = Duration(seconds: 7);

  final _pages = PageController();
  _Lang _lang = _Lang.en;
  int _index = 0;
  bool _playing = true;
  Timer? _timer;

  bool get _last => _index == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No auto-play for people who turned animations off.
    if (MediaQuery.disableAnimationsOf(context)) _playing = false;
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_seenKey, true);
      if (mounted && p.getString(_langKey) == 'bn') {
        setState(() => _lang = _Lang.bn);
      }
    } catch (_) {}
  }

  Future<void> _setLang(_Lang l) async {
    setState(() => _lang = l);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_langKey, l.name);
    } catch (_) {}
  }

  void _schedule() {
    _timer?.cancel();
    if (!_playing || _last) return;
    _timer = Timer(_slideTime, () {
      if (mounted) _go(_index + 1, byUser: false);
    });
  }

  void _go(int to, {bool byUser = true}) {
    final next = to.clamp(0, _slides.length - 1);
    if (byUser) _playing = false;
    _pages.animateToPage(next,
        duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  void _onPage(int i) {
    setState(() => _index = i);
    _schedule();
  }

  void _togglePlay() {
    setState(() => _playing = !_playing);
    if (_playing && _last) {
      _pages.jumpToPage(0);
    } else {
      _schedule();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    final example = slide.example;
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * 0.88),
      child: AppSheet(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
        child: Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Story-style progress: one bar per step.
              Semantics(
                label:
                    '${_t(_ui.step, _lang)} ${_index + 1} / ${_slides.length}',
                child: Row(
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: _ProgressBar(
                            key: ValueKey('bar-$i-${i == _index}-$_playing'),
                            state: i < _index
                                ? 1
                                : i > _index
                                    ? 0
                                    : null,
                            running: i == _index && _playing && !_last,
                            duration: _slideTime,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              // Title, language, play/pause, close.
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(_t(_ui.title, _lang),
                          style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  _LangSwitch(lang: _lang, onChanged: _setLang),
                  IconButton(
                    tooltip: _playing ? _t(_ui.pause, _lang) : _t(_ui.play, _lang),
                    onPressed: _togglePlay,
                    icon: Icon(
                        _playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: AppColors.title),
                  ),
                  IconButton(
                    tooltip: _t(_ui.close, _lang),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.title),
                  ),
                ],
              ),
              Flexible(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: _onPage,
                  itemBuilder: (_, i) => _SlideView(
                    slide: _slides[i],
                    lang: _lang,
                    first: i == 0,
                    active: i == _index,
                    onTouch: () {
                      if (_playing) setState(() => _playing = false);
                      _timer?.cancel();
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              // Back · dots · Next / Start chatting.
              Row(
                children: [
                  SizedBox(
                    width: 88,
                    child: _index > 0
                        ? TextButton(
                            onPressed: () => _go(_index - 1),
                            child: Text(_t(_ui.back, _lang)),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          _Dot(
                            active: i == _index,
                            label: '${_t(_ui.step, _lang)} ${i + 1}',
                            onTap: () => _go(i),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 88,
                    child: _last
                        ? null
                        : TextButton(
                            onPressed: () => _go(_index + 1),
                            child: Text(_t(_ui.next, _lang)),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              if (example != null)
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, _t(example, _lang)),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(_t(_ui.tryIt, _lang)),
                )
              else if (_last)
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_t(_ui.start, _lang)),
                )
              else
                // Keeps the sheet from jumping between slides.
                const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

/// One step: a picture, the title, what to know and (maybe) the example
/// typed into a pretend chat box.
class _SlideView extends StatelessWidget {
  final _Slide slide;
  final _Lang lang;
  final bool first;
  final bool active;
  final VoidCallback onTouch;
  const _SlideView({
    required this.slide,
    required this.lang,
    required this.first,
    required this.active,
    required this.onTouch,
  });

  @override
  Widget build(BuildContext context) {
    final example = slide.example;
    return Listener(
      onPointerDown: (_) => onTouch(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Column(
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: AppColors.brand50,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: first
                  ? NijoAvatar(size: 84, mood: NijoMood.happy, animate: active)
                  : Icon(slide.icon, size: 48, color: AppColors.brand700),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(_t(slide.title, lang),
                textAlign: TextAlign.center, style: AppText.title),
            const SizedBox(height: AppSpacing.s8),
            Text(_t(slide.body, lang),
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.body)),
            if (example != null) ...[
              const SizedBox(height: AppSpacing.s16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_t(_ui.typesIn, lang),
                    style: AppText.caption.copyWith(color: AppColors.muted)),
              ),
              const SizedBox(height: AppSpacing.s4),
              _TypingBox(text: _t(example, lang), play: active),
            ],
          ],
        ),
      ),
    );
  }
}

/// A pretend chat box that types [text] out, waits, and starts again
/// (web: useLoopTyping). Shows it all at once when animations are off.
class _TypingBox extends StatefulWidget {
  final String text;
  final bool play;
  const _TypingBox({required this.text, required this.play});

  @override
  State<_TypingBox> createState() => _TypingBoxState();
}

class _TypingBoxState extends State<_TypingBox> {
  Timer? _timer;
  int _shown = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(_TypingBox old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.play != widget.play) _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _restart() {
    _timer?.cancel();
    final chars = widget.text.characters.length;
    if (!widget.play || MediaQuery.disableAnimationsOf(context)) {
      _shown = chars;
      return;
    }
    _shown = 0;
    var pause = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!mounted) return;
      if (_shown < chars) {
        setState(() => _shown++);
      } else if (++pause > 30) {
        pause = 0;
        setState(() => _shown = 0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text.characters.take(_shown).toString();
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s12, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
        decoration: BoxDecoration(
          color: AppColors.sunken,
          borderRadius: AppRadius.fullAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(color: AppColors.title)),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.brand950,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_upward_rounded,
                  size: 16, color: AppColors.surface),
            ),
          ],
        ),
      ),
    );
  }
}

/// One step's progress bar: full (1), empty (0), or filling over
/// [duration] while [running] (null state = the current step).
class _ProgressBar extends StatelessWidget {
  final double? state;
  final bool running;
  final Duration duration;
  const _ProgressBar({
    super.key,
    required this.state,
    required this.running,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    Widget bar(double v) => ClipRRect(
          borderRadius: AppRadius.fullAll,
          child: LinearProgressIndicator(
            value: v,
            minHeight: 3,
            backgroundColor: AppColors.border,
            color: AppColors.brand700,
          ),
        );
    if (state != null) return bar(state!);
    if (!running) return bar(1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      builder: (_, v, _) => bar(v),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool active;
  final String label;
  final VoidCallback onTap;
  const _Dot({required this.active, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 12,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 16 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? AppColors.brand700 : AppColors.borderStrong,
              borderRadius: AppRadius.fullAll,
            ),
          ),
        ),
      ),
    );
  }
}

/// English | বাংলা pill.
class _LangSwitch extends StatelessWidget {
  final _Lang lang;
  final ValueChanged<_Lang> onChanged;
  const _LangSwitch({required this.lang, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(_Lang l, String label) {
      final on = l == lang;
      return Semantics(
        selected: on,
        button: true,
        child: InkWell(
          onTap: () => onChanged(l),
          borderRadius: AppRadius.fullAll,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
            decoration: BoxDecoration(
              color: on ? AppColors.surface : null,
              borderRadius: AppRadius.fullAll,
            ),
            child: Text(label,
                style: AppText.caption.copyWith(
                    color: on ? AppColors.brand950 : AppColors.muted,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.fullAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(_Lang.en, 'English'),
          option(_Lang.bn, 'বাংলা'),
        ],
      ),
    );
  }
}
