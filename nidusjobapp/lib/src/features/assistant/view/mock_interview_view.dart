import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Practise interview questions with Nijo: one question at a time, type the
/// answer, Nijo rates it (0–10) and says how to make it stronger (web:
/// `/jobseeker/assistant/mock-interview`). `?job=<id>` practises for a job.
/// Typing only for now — the web's voice answers need a mic permission.
class MockInterviewView extends ConsumerStatefulWidget {
  static const routePath = '/assistant/mock-interview';
  static String location({int? jobId}) =>
      jobId == null ? routePath : '$routePath?job=$jobId';

  final int? jobId;
  const MockInterviewView({super.key, this.jobId});

  @override
  ConsumerState<MockInterviewView> createState() => _MockInterviewViewState();
}

enum _Phase { ask, scoring, feedback, done }

class _MockInterviewViewState extends ConsumerState<MockInterviewView> {
  final _answer = TextEditingController();
  PracticeSet? _set;
  String? _loadError;
  int _index = 0;
  _Phase _phase = _Phase.ask;
  AnswerScore? _result;
  final _scores = <int?>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _set = null;
      _loadError = null;
    });
    final r = await ref
        .read(assistantRepositoryProvider)
        .getPracticeQuestions(jobId: widget.jobId);
    if (!mounted) return;
    r.fold((f) => setState(() => _loadError = f.message),
        (s) => setState(() => _set = s));
  }

  Future<void> _submit() async {
    final s = _set!;
    final text = _answer.text.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _phase = _Phase.scoring;
      _error = null;
    });
    final r = await ref.read(assistantRepositoryProvider).scoreAnswer(
          question: s.questions[_index],
          answer: text,
          jobId: s.jobId,
        );
    if (!mounted) return;
    r.fold(
      (f) => setState(() {
        _phase = _Phase.ask;
        _error = f.message;
      }),
      (score) => setState(() {
        _result = score;
        _scores.add(score.score);
        _phase = _Phase.feedback;
      }),
    );
  }

  void _next() {
    final last = _index + 1 >= _set!.questions.length;
    setState(() {
      if (last) {
        _phase = _Phase.done;
      } else {
        _index++;
        _phase = _Phase.ask;
        _result = null;
        _answer.clear();
      }
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _phase = _Phase.ask;
      _result = null;
      _scores.clear();
      _answer.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _set;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Mock interview', showBell: false),
      body: _loadError != null
          ? AppErrorState(message: _loadError!, onRetry: _load)
          : s == null
              ? const Center(child: CircularProgressIndicator())
              : s.questions.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.record_voice_over_outlined,
                      title: 'No questions right now',
                      message: 'Please try again in a little while.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                          AppSpacing.s16, AppSpacing.s16, AppSpacing.s32),
                      children: [
                        Text(
                          s.jobTitle != null
                              ? 'Practising for ${s.jobTitle}${s.company != null ? ' at ${s.company}' : ''}'
                              : 'General practice',
                          style: AppText.label.copyWith(color: AppColors.body),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        if (_phase == _Phase.done) _results(s) else _question(s),
                      ],
                    ),
    );
  }

  Widget _question(PracticeSet s) {
    final total = s.questions.length;
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Question ${_index + 1} of $total',
                style: AppText.caption.copyWith(color: AppColors.muted)),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.fullAll,
                child: LinearProgressIndicator(
                  value: (_index + (_phase == _Phase.feedback ? 1 : 0)) / total,
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  color: AppColors.brand600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NijoAvatar(
                size: 40,
                mood: _phase == _Phase.scoring
                    ? NijoMood.thinking
                    : _phase == _Phase.feedback && (result?.score ?? 0) >= 7
                        ? NijoMood.happy
                        : NijoMood.listening,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NIJO ASKS',
                        style: AppText.micro.copyWith(
                            color: AppColors.brand700,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6)),
                    const SizedBox(height: AppSpacing.s4),
                    Text(s.questions[_index], style: AppText.subtitle),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        if (_phase == _Phase.feedback && result != null)
          _feedback(result, last: _index + 1 >= total)
        else ...[
          TextField(
            controller: _answer,
            enabled: _phase == _Phase.ask,
            minLines: 5,
            maxLines: 10,
            maxLength: 3000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Type your answer as you would say it…',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: Text(_error!,
                  style: AppText.label.copyWith(color: AppColors.errorText)),
            ),
          FilledButton(
            onPressed: _phase == _Phase.ask && _answer.text.trim().isNotEmpty
                ? _submit
                : null,
            child: Text(_phase == _Phase.scoring
                ? 'Nijo is listening back…'
                : 'Submit answer'),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text('Each answer Nijo rates uses one Nijo message.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.muted)),
        ],
      ],
    );
  }

  Widget _feedback(AnswerScore r, {required bool last}) {
    final score = r.score;
    final tone = score == null
        ? AppTone.neutral
        : score >= 7
            ? AppTone.success
            : score >= 5
                ? AppTone.warning
                : AppTone.error;
    Widget list(String title, IconData icon, Color color, List<String> items) =>
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
              for (final t in items)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(icon, size: 16, color: color),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(t,
                            style: AppText.label.copyWith(color: AppColors.body)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: tone.soft, shape: BoxShape.circle),
                child: Text(score == null ? '—' : '$score',
                    style: AppText.headline.copyWith(color: tone.text)),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.verdict ?? "Here's my feedback", style: AppText.subtitle),
                    if (score != null)
                      Text('$score / 10',
                          style: AppText.caption.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          if (r.strengths.isNotEmpty)
            list('What worked', Icons.check_circle_outline_rounded,
                AppColors.success, r.strengths),
          if (r.improve.isNotEmpty)
            list('To make it stronger', Icons.trending_up_rounded,
                AppColors.warningText, r.improve),
          if (r.betterAnswer != null) ...[
            const SizedBox(height: AppSpacing.s12),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: const BoxDecoration(
                color: AppColors.sunken,
                borderRadius: AppRadius.mdAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('A stronger answer could be',
                      style: AppText.caption.copyWith(
                          color: AppColors.brand700, fontWeight: FontWeight.w600)),
                  const SizedBox(height: AppSpacing.s4),
                  SelectableText(r.betterAnswer!,
                      style: AppText.label.copyWith(color: AppColors.title)),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          FilledButton.icon(
            onPressed: _next,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(last ? 'See my results' : 'Next question'),
          ),
        ],
      ),
    );
  }

  Widget _results(PracticeSet s) {
    final rated = _scores.whereType<int>().toList();
    final avg = rated.isEmpty
        ? null
        : (rated.reduce((a, b) => a + b) / rated.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              NijoAvatar(
                  size: 88,
                  mood: (avg ?? 0) >= 7 ? NijoMood.celebrate : NijoMood.happy),
              const SizedBox(height: AppSpacing.s12),
              const Text('Interview done!', style: AppText.headline),
              const SizedBox(height: AppSpacing.s4),
              Text(
                avg == null
                    ? 'Nice work getting through it.'
                    : 'Your average: ${avg.toStringAsFixed(1)} / 10. '
                        '${avg >= 7 ? "You're ready — go get it." : "A little more practice and you'll shine."}',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.body),
              ),
              const SizedBox(height: AppSpacing.s12),
              for (final (i, q) in s.questions.indexed)
                if (i < _scores.length)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(q,
                              style: AppText.label.copyWith(color: AppColors.body),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        AppStatusChip(
                          label: _scores[i] == null ? '—' : '${_scores[i]}/10',
                          tone: (_scores[i] ?? 0) >= 7
                              ? AppTone.success
                              : (_scores[i] ?? 0) >= 5
                                  ? AppTone.warning
                                  : AppTone.error,
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        FilledButton(onPressed: _restart, child: const Text('Practise again')),
        const SizedBox(height: AppSpacing.s8),
        OutlinedButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
          child: const Text('Back to Nijo'),
        ),
      ],
    );
  }
}
