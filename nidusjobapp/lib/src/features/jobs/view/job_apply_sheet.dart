import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

enum _ResumeChoice { none, ai, saved }

enum _CoverChoice { skip, ai, manual }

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

  @override
  void dispose() {
    _coverController.dispose();
    super.dispose();
  }

  bool get _canProceed {
    if (_step == 0) {
      return _resumeChoice == _ResumeChoice.ai ||
          (_resumeChoice == _ResumeChoice.saved && _selectedResume != null);
    }
    return true;
  }

  void _next() {
    if (_step < 2) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _submit() async {
    if (_resumeChoice == _ResumeChoice.ai) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('AI resume tailoring is coming soon. Please select a saved resume.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.grey700,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.applyToJob(
      jobId: widget.job.id,
      resumeId: _resumeChoice == _ResumeChoice.saved ? _selectedResume?.id : null,
      coverLetterText: _coverChoice == _CoverChoice.manual
          ? _coverController.text.trim()
          : null,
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      builder: (ctx, scrollCtrl) => Container(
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
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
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
                          onChoiceChanged: (c) => setState(() {
                            _resumeChoice = c;
                            if (c != _ResumeChoice.saved) _selectedResume = null;
                          }),
                          onResumeSelected: (r) =>
                              setState(() => _selectedResume = r),
                        ),
                      1 => _CoverLetterStep(
                          coverChoice: _coverChoice,
                          controller: _coverController,
                          onChoiceChanged: (c) =>
                              setState(() => _coverChoice = c),
                        ),
                      _ => _ReviewStep(
                          job: widget.job,
                          resumeChoice: _resumeChoice,
                          selectedResume: _selectedResume,
                          coverChoice: _coverChoice,
                          coverText: _coverController.text,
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
  final ValueChanged<_ResumeChoice> onChoiceChanged;
  final ValueChanged<ResumeModel> onResumeSelected;

  const _ResumeStep({
    required this.resumeChoice,
    required this.selectedResume,
    required this.resumes,
    required this.onChoiceChanged,
    required this.onResumeSelected,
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
        _OptionCard(
          selected: resumeChoice == _ResumeChoice.ai,
          onTap: () => onChoiceChanged(_ResumeChoice.ai),
          leadingBg: AppColors.primary.withValues(alpha: 0.09),
          leadingIcon: Icons.auto_awesome,
          leadingIconColor: AppColors.primary,
          title: 'Generate AI Tailored Resume',
          subtitle: 'Optimized specifically for this job',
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
  final ValueChanged<_CoverChoice> onChoiceChanged;

  const _CoverLetterStep({
    required this.coverChoice,
    required this.controller,
    required this.onChoiceChanged,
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
        _OptionCard(
          selected: coverChoice == _CoverChoice.ai,
          onTap: () => onChoiceChanged(_CoverChoice.ai),
          leadingBg: AppColors.primary.withValues(alpha: 0.09),
          leadingIcon: Icons.auto_awesome,
          leadingIconColor: AppColors.primary,
          title: 'Generate with AI',
          subtitle: 'Tailored to this job and your profile',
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

  const _ReviewStep({
    required this.job,
    required this.resumeChoice,
    required this.selectedResume,
    required this.coverChoice,
    required this.coverText,
  });

  @override
  Widget build(BuildContext context) {
    final resumeLabel = resumeChoice == _ResumeChoice.ai
        ? 'AI Tailored Resume'
        : (selectedResume?.displayName ?? '—');
    final resumeSub = resumeChoice == _ResumeChoice.ai
        ? 'Generated specifically for this job'
        : 'Your saved resume';

    final coverLabel = switch (coverChoice) {
      _CoverChoice.skip => 'No Cover Letter',
      _CoverChoice.ai => 'AI Generated Cover Letter',
      _CoverChoice.manual => coverText.isNotEmpty
          ? '"${coverText.substring(0, coverText.length.clamp(0, 55))}…"'
          : 'Manual (empty)',
    };
    final coverSub = switch (coverChoice) {
      _CoverChoice.skip => 'Skipped',
      _CoverChoice.ai => 'Generated for this job',
      _CoverChoice.manual => 'Written manually',
    };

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
        ),
        const SizedBox(height: 10),
        _ReviewRow(
          icon: Icons.mail_outline_rounded,
          label: 'COVER LETTER',
          value: coverLabel,
          subtitle: coverSub,
        ),
        const SizedBox(height: 20),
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

  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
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
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
                              color: AppColors.primaryDark.withValues(alpha: 0.25),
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
                              color: AppColors.primaryDark.withValues(alpha: 0.28),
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

// ── Shared Widgets ─────────────────────────────────────────────────────────────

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
