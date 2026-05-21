import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/resume/repository/resume_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

enum _ResumeChoice { none, ai, saved }

enum _CoverChoice { skip, ai, manual }

enum _AiAssetState { idle, loading, done, error }

class JobApplySheet extends ConsumerStatefulWidget {
  final JobModel job;

  const JobApplySheet({super.key, required this.job});

  static Future<bool> show(BuildContext context, JobModel job) async {
    final container = ProviderScope.containerOf(context);
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: JobApplySheet(job: job),
      ),
    );
    return result ?? false;
  }

  @override
  ConsumerState<JobApplySheet> createState() => _JobApplySheetState();
}

class _JobApplySheetState extends ConsumerState<JobApplySheet> {
  int _step = 0;
  _ResumeChoice _resumeChoice = _ResumeChoice.none;
  ResumeModel? _selectedResume;
  _CoverChoice _coverChoice = _CoverChoice.skip;
  final _coverController = TextEditingController();
  bool _isSubmitting = false;

  // AI resume state
  _AiAssetState _aiResumeState = _AiAssetState.idle;
  int? _aiResumeId;
  String? _aiResumeError;
  // Cached from step 1 so a retry after PDF/upload failure skips re-charging the user.
  Map<String, dynamic>? _aiResumeData;

  // AI cover letter state
  _AiAssetState _aiCoverState = _AiAssetState.idle;
  String? _aiCoverError;

  @override
  void dispose() {
    _coverController.dispose();
    super.dispose();
  }

  bool get _canProceed {
    if (_step == 0) {
      if (_resumeChoice == _ResumeChoice.ai) {
        return _aiResumeState == _AiAssetState.done && _aiResumeId != null;
      }
      return _resumeChoice == _ResumeChoice.saved && _selectedResume != null;
    }
    if (_step == 1) {
      if (_coverChoice == _CoverChoice.ai) {
        return _aiCoverState == _AiAssetState.done;
      }
      return true;
    }
    return true;
  }

  void _next() {
    if (_step < 2) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _generateAiResume() async {
    setState(() {
      _aiResumeState = _AiAssetState.loading;
      _aiResumeError = null;
    });

    final jobRepo = JobRepository(dio: ref.read(dioProvider));

    // Step 1: generate resume data (consumes AI credit).
    // Skipped on retry if already cached — avoids double-charging.
    if (_aiResumeData == null) {
      final dataResult = await jobRepo.generateResumeData(widget.job.id);
      if (!mounted) return;
      final data = dataResult.fold<Map<String, dynamic>?>(
        (failure) {
          setState(() {
            _aiResumeState = _AiAssetState.error;
            _aiResumeError = failure.message;
          });
          return null;
        },
        (d) => d,
      );
      if (data == null) return;
      _aiResumeData = data;
    }

    // Step 2: render PDF from cached data (no credit consumed).
    final pdfResult = await jobRepo.renderResumePdf(_aiResumeData!);
    if (!mounted) return;

    await pdfResult.fold(
      (failure) async {
        setState(() {
          _aiResumeState = _AiAssetState.error;
          _aiResumeError = failure.message;
        });
      },
      (pdfBytes) async {
        final resumeRepo = ResumeRepository(dio: ref.read(dioProvider));
        final uploadResult = await resumeRepo.uploadResumeBytesAndGetId(
          pdfBytes,
          'ai_resume_job_${widget.job.id}.pdf',
        );
        if (!mounted) return;
        uploadResult.fold(
          (failure) => setState(() {
            _aiResumeState = _AiAssetState.error;
            _aiResumeError = failure.message;
          }),
          (resume) {
            ref.invalidate(resumeProvider); // keep resume list in sync
            setState(() {
              _aiResumeState = _AiAssetState.done;
              _aiResumeId = resume.id;
            });
          },
        );
      },
    );
  }

  Future<void> _generateAiCoverLetter() async {
    setState(() {
      _aiCoverState = _AiAssetState.loading;
      _aiCoverError = null;
    });

    final jobRepo = JobRepository(dio: ref.read(dioProvider));
    final result = await jobRepo.generateCoverLetter(widget.job.id);

    if (!mounted) return;

    result.fold(
      (failure) => setState(() {
        _aiCoverState = _AiAssetState.error;
        _aiCoverError = failure.message;
      }),
      (coverLetter) {
        _coverController.text = coverLetter;
        setState(() => _aiCoverState = _AiAssetState.done);
      },
    );
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    final repo = JobRepository(dio: ref.read(dioProvider));

    final resumeId = _resumeChoice == _ResumeChoice.ai
        ? _aiResumeId
        : (_resumeChoice == _ResumeChoice.saved ? _selectedResume?.id : null);

    final String? coverLetter;
    if (_coverChoice == _CoverChoice.skip) {
      coverLetter = null;
    } else {
      final text = _coverController.text.trim();
      coverLetter = text.isNotEmpty ? text : null;
    }

    final result = await repo.applyToJob(
      jobId: widget.job.id,
      resumeId: resumeId,
      coverLetterText: coverLetter,
    );

    if (!mounted) return;

    result.fold(
      (failure) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red.shade600,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      (_) => Navigator.pop(context, true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resumes = ref.watch(resumeProvider).asData?.value ?? [];

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      snap: true,
      snapSizes: const [0.88, 0.95],
      builder: (ctx, scrollCtrl) => AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              _Handle(),
              _SheetHeader(
                job: widget.job,
                step: _step,
                onClose: () => Navigator.pop(ctx, false),
              ),
              const Divider(height: 1, color: Color(0xFFF0F3F8)),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _ResumeStep(
                          resumeChoice: _resumeChoice,
                          selectedResume: _selectedResume,
                          resumes: resumes,
                          aiState: _aiResumeState,
                          aiError: _aiResumeError,
                          onChoiceChanged: (c) => setState(() {
                            _resumeChoice = c;
                            if (c != _ResumeChoice.saved) {
                              _selectedResume = null;
                            }
                          }),
                          onResumeSelected: (r) =>
                              setState(() => _selectedResume = r),
                          onGenerateAiResume: _generateAiResume,
                        ),
                      1 => _CoverLetterStep(
                          coverChoice: _coverChoice,
                          controller: _coverController,
                          aiState: _aiCoverState,
                          aiError: _aiCoverError,
                          onChoiceChanged: (c) =>
                              setState(() => _coverChoice = c),
                          onGenerateAiCover: _generateAiCoverLetter,
                        ),
                      _ => _ReviewStep(
                          job: widget.job,
                          resumeChoice: _resumeChoice,
                          selectedResume: _selectedResume,
                          coverChoice: _coverChoice,
                          coverText: _coverController.text,
                          resumeIsAiGenerated: _resumeChoice ==
                                  _ResumeChoice.ai &&
                              _aiResumeState == _AiAssetState.done,
                          coverIsAiGenerated: _coverChoice ==
                                  _CoverChoice.ai &&
                              _aiCoverState == _AiAssetState.done,
                        ),
                    },
                  ),
                ),
              ),
            ),
            _BottomBar(
              step: _step,
              canProceed: _canProceed,
              isSubmitting: _isSubmitting,
              onBack: _step > 0 && !_isSubmitting ? _back : null,
              onNext: _step < 2 ? (_canProceed ? _next : null) : null,
              onSubmit: _step == 2 && !_isSubmitting ? _submit : null,
            ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Handle ─────────────────────────────────────────────────────────────────────

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFDDE3EE),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// ── Sheet Header ───────────────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  final JobModel job;
  final int step;
  final VoidCallback onClose;

  const _SheetHeader({
    required this.job,
    required this.step,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Apply for this Job',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4F6F8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.grey500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${job.title} · ${job.company}',
            style: TextStyle(fontSize: 12, color: AppColors.grey500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 20),
          _StepIndicator(step: step),
        ],
      ),
    );
  }
}

// ── Step Indicator ─────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  static const _labels = ['Resume', 'Cover Letter', 'Review'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 1.5,
                margin: const EdgeInsets.only(bottom: 18),
                color: step > i - 1
                    ? AppColors.primary
                    : const Color(0xFFE8EDF5),
              ),
            ),
          _StepDot(index: i, current: step, label: _labels[i]),
        ],
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int current;
  final String label;

  const _StepDot({
    required this.index,
    required this.current,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = current > index;
    final isActive = current == index;
    final active = isActive || isCompleted;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.primary : Colors.transparent,
            border: Border.all(
              color: active ? AppColors.primary : const Color(0xFFD0D5DD),
              width: 1.5,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : const Color(0xFFB0B8C8),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
            color: active ? AppColors.primary : const Color(0xFFB0B8C8),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

// ── Step 1: Resume ─────────────────────────────────────────────────────────────

class _ResumeStep extends StatelessWidget {
  final _ResumeChoice resumeChoice;
  final ResumeModel? selectedResume;
  final List<ResumeModel> resumes;
  final _AiAssetState aiState;
  final String? aiError;
  final ValueChanged<_ResumeChoice> onChoiceChanged;
  final ValueChanged<ResumeModel> onResumeSelected;
  final VoidCallback onGenerateAiResume;

  const _ResumeStep({
    required this.resumeChoice,
    required this.selectedResume,
    required this.resumes,
    required this.aiState,
    required this.aiError,
    required this.onChoiceChanged,
    required this.onResumeSelected,
    required this.onGenerateAiResume,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose Your Resume',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Attach a resume to strengthen your application',
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
        const SizedBox(height: 20),
        _AiResumeCard(
          selected: resumeChoice == _ResumeChoice.ai,
          aiState: aiState,
          aiError: aiError,
          onTap: () => onChoiceChanged(_ResumeChoice.ai),
          onGenerate: onGenerateAiResume,
        ),
        const SizedBox(height: 12),
        _SavedResumeCard(
          resumeChoice: resumeChoice,
          selectedResume: selectedResume,
          resumes: resumes,
          onTap: () => onChoiceChanged(_ResumeChoice.saved),
          onResumeSelected: onResumeSelected,
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ── AI Resume Card ─────────────────────────────────────────────────────────────

class _AiResumeCard extends StatelessWidget {
  final bool selected;
  final _AiAssetState aiState;
  final String? aiError;
  final VoidCallback onTap;
  final VoidCallback onGenerate;

  const _AiResumeCard({
    required this.selected,
    required this.aiState,
    required this.aiError,
    required this.onTap,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome,
                          size: 20, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Generate AI Tailored Resume',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const _AiBadge(),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Optimized specifically for this job',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9EA3AE),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RadioDot(selected: selected),
                  ],
                ),
              ),
            ),
            if (selected) ...[
              Container(
                height: 1,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: _AiResumeExpandedContent(
                  aiState: aiState,
                  aiError: aiError,
                  onGenerate: onGenerate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AiResumeExpandedContent extends StatelessWidget {
  final _AiAssetState aiState;
  final String? aiError;
  final VoidCallback onGenerate;

  const _AiResumeExpandedContent({
    required this.aiState,
    required this.aiError,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return switch (aiState) {
      _AiAssetState.idle => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiFeatureNotice(
              message:
                  'AI will analyze this job and craft a tailored resume from your profile. This uses AI credits from your subscription.',
            ),
            const SizedBox(height: 12),
            _AiGenerateButton(
              label: 'Generate Tailored Resume',
              onTap: onGenerate,
            ),
          ],
        ),
      _AiAssetState.loading => const _AiLoadingContent(
          message: 'Tailoring your resume for this job…',
          subMessage: 'This may take up to 60 seconds',
        ),
      _AiAssetState.done => Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded,
                  color: Colors.green.shade600, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Resume Ready',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade700,
                    ),
                  ),
                  Text(
                    'Saved to your resume library',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.grey500),
                  ),
                ],
              ),
            ),
          ],
        ),
      _AiAssetState.error => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiErrorRow(message: aiError ?? 'Generation failed.'),
            const SizedBox(height: 10),
            _AiGenerateButton(
              label: 'Try Again',
              onTap: onGenerate,
            ),
          ],
        ),
    };
  }
}

// ── Saved Resume Card ──────────────────────────────────────────────────────────

class _SavedResumeCard extends StatelessWidget {
  final _ResumeChoice resumeChoice;
  final ResumeModel? selectedResume;
  final List<ResumeModel> resumes;
  final VoidCallback onTap;
  final ValueChanged<ResumeModel> onResumeSelected;

  const _SavedResumeCard({
    required this.resumeChoice,
    required this.selectedResume,
    required this.resumes,
    required this.onTap,
    required this.onResumeSelected,
  });

  bool get _selected => resumeChoice == _ResumeChoice.saved;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _selected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: _selected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _selected
                            ? AppColors.primary.withValues(alpha: 0.09)
                            : const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: _selected
                            ? AppColors.primary
                            : AppColors.grey400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Use a Saved Resume',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            resumes.isEmpty
                                ? 'No resumes uploaded yet'
                                : 'Choose from your uploaded resumes',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9EA3AE),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RadioDot(selected: _selected),
                  ],
                ),
              ),
            ),
            if (_selected) ...[
              Container(
                height: 1,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              if (resumes.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.orange.shade400),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No resumes found. Upload one from your Profile.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey600),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...resumes.map(
                  (r) => _ResumeListItem(
                    resume: r,
                    isSelected: selectedResume?.id == r.id,
                    onTap: () => onResumeSelected(r),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResumeListItem extends StatelessWidget {
  final ResumeModel resume;
  final bool isSelected;
  final VoidCallback onTap;

  const _ResumeListItem({
    required this.resume,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.grey400,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resume.displayName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFF2D3A50),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (resume.isPrimary) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Primary',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _RadioDot(selected: isSelected),
          ],
        ),
      ),
    );
  }
}

// ── Step 2: Cover Letter ───────────────────────────────────────────────────────

class _CoverLetterStep extends StatelessWidget {
  final _CoverChoice coverChoice;
  final TextEditingController controller;
  final _AiAssetState aiState;
  final String? aiError;
  final ValueChanged<_CoverChoice> onChoiceChanged;
  final VoidCallback onGenerateAiCover;

  const _CoverLetterStep({
    required this.coverChoice,
    required this.controller,
    required this.aiState,
    required this.aiError,
    required this.onChoiceChanged,
    required this.onGenerateAiCover,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add a Cover Letter',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Optional — cover letters increase your interview chances',
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
        const SizedBox(height: 20),
        _OptionCard(
          selected: coverChoice == _CoverChoice.skip,
          onTap: () => onChoiceChanged(_CoverChoice.skip),
          leadingBg: coverChoice == _CoverChoice.skip
              ? AppColors.primary.withValues(alpha: 0.09)
              : const Color(0xFFF5F7FA),
          leadingIcon: Icons.remove_circle_outline,
          leadingIconColor: coverChoice == _CoverChoice.skip
              ? AppColors.primary
              : AppColors.grey400,
          title: 'Skip for now',
          subtitle: 'Submit without a cover letter',
        ),
        const SizedBox(height: 12),
        _AiCoverCard(
          selected: coverChoice == _CoverChoice.ai,
          aiState: aiState,
          aiError: aiError,
          controller: controller,
          onTap: () => onChoiceChanged(_CoverChoice.ai),
          onGenerate: onGenerateAiCover,
        ),
        const SizedBox(height: 12),
        _ManualCoverCard(
          selected: coverChoice == _CoverChoice.manual,
          controller: controller,
          onTap: () => onChoiceChanged(_CoverChoice.manual),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ── AI Cover Letter Card ───────────────────────────────────────────────────────

class _AiCoverCard extends StatelessWidget {
  final bool selected;
  final _AiAssetState aiState;
  final String? aiError;
  final TextEditingController controller;
  final VoidCallback onTap;
  final VoidCallback onGenerate;

  const _AiCoverCard({
    required this.selected,
    required this.aiState,
    required this.aiError,
    required this.controller,
    required this.onTap,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome,
                          size: 20, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Generate with AI',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const _AiBadge(),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Tailored to this job and your profile',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9EA3AE),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RadioDot(selected: selected),
                  ],
                ),
              ),
            ),
            if (selected) ...[
              Container(
                height: 1,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: _AiCoverExpandedContent(
                  aiState: aiState,
                  aiError: aiError,
                  controller: controller,
                  onGenerate: onGenerate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AiCoverExpandedContent extends StatelessWidget {
  final _AiAssetState aiState;
  final String? aiError;
  final TextEditingController controller;
  final VoidCallback onGenerate;

  const _AiCoverExpandedContent({
    required this.aiState,
    required this.aiError,
    required this.controller,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return switch (aiState) {
      _AiAssetState.idle => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiFeatureNotice(
              message:
                  'AI will craft a personalised cover letter based on your profile and this job. This uses AI credits from your subscription.',
            ),
            const SizedBox(height: 12),
            _AiGenerateButton(
              label: 'Generate Cover Letter',
              onTap: onGenerate,
            ),
          ],
        ),
      _AiAssetState.loading => const _AiLoadingContent(
          message: 'Generating your cover letter…',
          subMessage: 'This may take up to 60 seconds',
        ),
      _AiAssetState.done => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  'AI generated — you may edit before submitting',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.primary.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 8,
              minLines: 5,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText: 'Your cover letter will appear here…',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey400,
                  height: 1.5,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      _AiAssetState.error => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiErrorRow(message: aiError ?? 'Generation failed.'),
            const SizedBox(height: 10),
            _AiGenerateButton(
              label: 'Try Again',
              onTap: onGenerate,
            ),
          ],
        ),
    };
  }
}

// ── Manual Cover Letter Card ───────────────────────────────────────────────────

class _ManualCoverCard extends StatelessWidget {
  final bool selected;
  final TextEditingController controller;
  final VoidCallback onTap;

  const _ManualCoverCard({
    required this.selected,
    required this.controller,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.09)
                            : const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color:
                            selected ? AppColors.primary : AppColors.grey400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Write Manually',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Type your own cover letter',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9EA3AE),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RadioDot(selected: selected),
                  ],
                ),
              ),
            ),
            if (selected) ...[
              Container(
                  height: 1, color: AppColors.primary.withValues(alpha: 0.12)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: controller,
                  maxLines: 6,
                  minLines: 4,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textDark,
                    height: 1.5,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'Dear Hiring Manager,\n\nI am excited to apply for...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: AppColors.grey400,
                      height: 1.5,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: Color(0xFFE8EDF5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: Color(0xFFE8EDF5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Step 3: Review ─────────────────────────────────────────────────────────────

class _ReviewStep extends StatelessWidget {
  final JobModel job;
  final _ResumeChoice resumeChoice;
  final ResumeModel? selectedResume;
  final _CoverChoice coverChoice;
  final String coverText;
  final bool resumeIsAiGenerated;
  final bool coverIsAiGenerated;

  const _ReviewStep({
    required this.job,
    required this.resumeChoice,
    required this.selectedResume,
    required this.coverChoice,
    required this.coverText,
    required this.resumeIsAiGenerated,
    required this.coverIsAiGenerated,
  });

  @override
  Widget build(BuildContext context) {
    final resumeLabel = resumeIsAiGenerated
        ? 'AI Tailored Resume'
        : (selectedResume?.displayName ?? '—');
    final resumeSub = resumeIsAiGenerated
        ? 'Generated specifically for this job'
        : 'Your saved resume';

    final coverLabel = switch (coverChoice) {
      _CoverChoice.skip => 'No Cover Letter',
      _CoverChoice.ai => coverIsAiGenerated
          ? 'AI Generated Cover Letter'
          : 'AI Generated (empty)',
      _CoverChoice.manual => coverText.isNotEmpty
          ? '"${coverText.substring(0, coverText.length.clamp(0, 55))}…"'
          : 'Manual (empty)',
    };
    final coverSub = switch (coverChoice) {
      _CoverChoice.skip => 'Skipped',
      _CoverChoice.ai => 'Generated for this job',
      _CoverChoice.manual => 'Written manually',
    };

    final bool hasAiContent = resumeIsAiGenerated || coverIsAiGenerated;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Review Your Application',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Check the details before submitting',
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Row(
            children: [
              if (job.companyLogoUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    job.companyLogoUrl!,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) =>
                        _FallbackLogo(name: job.company),
                  ),
                )
              else
                _FallbackLogo(name: job.company),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${job.company} · ${job.location}',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.grey500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ReviewRow(
          icon: Icons.description_outlined,
          label: 'RESUME',
          value: resumeLabel,
          subtitle: resumeSub,
          showAiBadge: resumeIsAiGenerated,
        ),
        const SizedBox(height: 10),
        _ReviewRow(
          icon: Icons.mail_outline_rounded,
          label: 'COVER LETTER',
          value: coverLabel,
          subtitle: coverSub,
          showAiBadge: coverIsAiGenerated,
        ),
        if (hasAiContent) ...[
          const SizedBox(height: 12),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFD166).withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome,
                    size: 14, color: Color(0xFFB87A00)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'This application includes AI-generated content',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF7A5300),
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can track your application status from your profile page.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _FallbackLogo extends StatelessWidget {
  final String name;
  const _FallbackLogo({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final bool showAiBadge;

  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    this.showAiBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FF),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFFB0B8C8),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showAiBadge) ...[
                      const SizedBox(width: 6),
                      const _AiBadge(),
                    ],
                  ],
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9EA3AE),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom Bar ─────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final int step;
  final bool canProceed;
  final bool isSubmitting;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final VoidCallback? onSubmit;

  const _BottomBar({
    required this.step,
    required this.canProceed,
    required this.isSubmitting,
    this.onBack,
    this.onNext,
    this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF0F3F8))),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Row(
          children: [
            if (step > 0)
              GestureDetector(
                onTap: onBack,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back_ios_rounded,
                        size: 13, color: AppColors.grey500),
                    const SizedBox(width: 4),
                    Text(
                      'Back',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            if (step < 2)
              GestureDetector(
                onTap: canProceed ? onNext : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 14),
                  decoration: BoxDecoration(
                    color: canProceed
                        ? AppColors.primaryDark
                        : const Color(0xFFE0E5EE),
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: canProceed
                        ? [
                            BoxShadow(
                              color:
                                  AppColors.primaryDark.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : [],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Next',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: canProceed
                              ? Colors.white
                              : AppColors.grey400,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: canProceed
                            ? Colors.white
                            : AppColors.grey400,
                      ),
                    ],
                  ),
                ),
              )
            else
              GestureDetector(
                onTap: onSubmit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: isSubmitting
                        ? []
                        : [
                            BoxShadow(
                              color: AppColors.primaryDark
                                  .withValues(alpha: 0.28),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Submit Application',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.check_circle_outline_rounded,
                                size: 16, color: Colors.white),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Shared Option Card ─────────────────────────────────────────────────────────

class _OptionCard extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Color leadingBg;
  final IconData leadingIcon;
  final Color leadingIconColor;
  final String title;
  final String subtitle;

  const _OptionCard({
    required this.selected,
    required this.onTap,
    required this.leadingBg,
    required this.leadingIcon,
    required this.leadingIconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: leadingBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(leadingIcon, size: 20, color: leadingIconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9EA3AE),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _RadioDot(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Radio Dot ──────────────────────────────────────────────────────────────────

class _RadioDot extends StatelessWidget {
  final bool selected;
  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.primary : Colors.transparent,
        border: Border.all(
          color: selected ? AppColors.primary : const Color(0xFFD0D5DD),
          width: 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            )
          : null,
    );
  }
}

// ── AI Shared Widgets ──────────────────────────────────────────────────────────

class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFFFD166).withValues(alpha: 0.6)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 9, color: Color(0xFFB87A00)),
          SizedBox(width: 3),
          Text(
            'AI',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB87A00),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiFeatureNotice extends StatelessWidget {
  final String message;
  const _AiFeatureNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: const Color(0xFFFFD166).withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, size: 14, color: Color(0xFFB87A00)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF7A5300),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiGenerateButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AiGenerateButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.auto_awesome, size: 15, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiLoadingContent extends StatelessWidget {
  final String message;
  final String subMessage;

  const _AiLoadingContent({
    required this.message,
    required this.subMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          message,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          subMessage,
          style: TextStyle(fontSize: 11, color: AppColors.grey500),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AiErrorRow extends StatelessWidget {
  final String message;
  const _AiErrorRow({required this.message});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, size: 16, color: Colors.red.shade400),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 12,
              color: Colors.red.shade600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
