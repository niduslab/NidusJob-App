import 'package:nidusjob_mobile/src/services/analytics/meta_events.dart';
import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/resume_template.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/screening_question_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/ai_resume_editor_screen.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/pdf_viewer_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/services/rating/rating_prompt.dart';
import 'package:share_plus/share_plus.dart';

enum _ResumeChoice { skip, ai, saved, upload }

enum _CoverChoice { skip, upload, manual, aiProfile, aiUpload, aiPrimary }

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
  _ResumeChoice _resumeChoice = _ResumeChoice.skip;
  ResumeModel? _selectedResume;
  _CoverChoice _coverChoice = _CoverChoice.skip;
  final _coverController = TextEditingController();
  final _additionalInfoController = TextEditingController();
  bool _isSubmitting = false;

  // AI resume state
  _AiAssetState _aiResumeState = _AiAssetState.idle;
  Uint8List? _aiResumeBytes;

  // The AI resume's template and photo (chosen in the editor).
  ResumeTemplate _aiTemplate = ResumeTemplate.fallback;
  String? _aiPhoto;
  String? _aiResumeError;
  String? _aiResumeErrorCode;
  Map<String, dynamic>? _aiResumeData;

  // Device resume upload state
  Uint8List? _uploadedResumeBytes;
  String? _uploadedResumeFilename;

  // Cover letter upload state
  Uint8List? _uploadedCoverBytes;
  String? _uploadedCoverFilename;

  // AI cover letter state
  _AiAssetState _aiCoverState = _AiAssetState.idle;
  String? _aiCoverError;
  String? _aiCoverErrorCode;
  // File used for "upload resume & generate" AI cover mode
  Uint8List? _coverAiFileBytes;
  String? _coverAiFilename;

  // Screening questions state (null = loading, [] = none / fetch failed)
  List<ScreeningQuestion>? _screeningQuestions;
  final Map<int, String> _screeningAnswers = {};

  @override
  void initState() {
    super.initState();
    _loadScreeningQuestions();
  }

  @override
  void dispose() {
    _coverController.dispose();
    _additionalInfoController.dispose();
    super.dispose();
  }

  Future<void> _loadScreeningQuestions() async {
    final jobId = int.tryParse(widget.job.id);
    if (jobId == null) {
      setState(() => _screeningQuestions = []);
      return;
    }
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getScreeningQuestions(jobId);
    if (!mounted) return;
    setState(() {
      result.fold(
        (_) => _screeningQuestions = [],
        (qs) => _screeningQuestions = qs,
      );
    });
  }

  bool get _hasScreeningQuestions =>
      _screeningQuestions != null && _screeningQuestions!.isNotEmpty;

  // 0=Resume, 1=Cover Letter, 2=Screening (optional), review=last
  int get _maxStep => _hasScreeningQuestions ? 3 : 2;

  List<String> get _stepLabels => _hasScreeningQuestions
      ? ['Resume', 'Cover letter', 'Screening', 'Review']
      : ['Resume', 'Cover letter', 'Review'];

  bool get _canProceed {
    if (_step == 0) {
      if (_resumeChoice == _ResumeChoice.ai) {
        return _aiResumeState == _AiAssetState.done && _aiResumeBytes != null;
      }
      if (_resumeChoice == _ResumeChoice.saved) return _selectedResume != null;
      if (_resumeChoice == _ResumeChoice.upload) return _uploadedResumeBytes != null;
      return false;
    }
    if (_step == 1) {
      if (_coverChoice == _CoverChoice.upload) return _uploadedCoverBytes != null;
      if (_coverChoice == _CoverChoice.aiProfile ||
          _coverChoice == _CoverChoice.aiUpload ||
          _coverChoice == _CoverChoice.aiPrimary) {
        return _aiCoverState == _AiAssetState.done;
      }
      return true;
    }
    if (_step == 2 && _hasScreeningQuestions) {
      final required = _screeningQuestions!.where((q) => q.isRequired);
      return required.every((q) {
        final ans = _screeningAnswers[q.id] ?? '';
        return ans.isNotEmpty;
      });
    }
    return true;
  }

  void _next() {
    if (_step < _maxStep) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _generateAiResume() async {
    setState(() {
      _aiResumeState = _AiAssetState.loading;
      _aiResumeError = null;
      _aiResumeErrorCode = null;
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
            _aiResumeErrorCode = failure.code;
          });
          return null;
        },
        (d) => d,
      );
      if (data == null) return;
      _aiResumeData = data;
    }

    // Step 2: render PDF bytes (no credit consumed, not saved to any slot).
    final pdfResult = await jobRepo.renderResumePdf(_aiResumeData!,
        template: _aiTemplate.id, photo: _aiTemplate.photo ? _aiPhoto : null);
    if (!mounted) return;

    pdfResult.fold(
      (failure) => setState(() {
        _aiResumeState = _AiAssetState.error;
        _aiResumeError = failure.message;
        _aiResumeErrorCode = failure.code;
      }),
      (bytes) => setState(() {
        _aiResumeBytes = bytes;
        _aiResumeState = _AiAssetState.done;
      }),
    );
  }

  Future<void> _pickResumeFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true,
    );
    if (!mounted || result == null) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _uploadedResumeBytes = file.bytes;
      _uploadedResumeFilename = file.name;
    });
  }

  Future<void> _viewAiResume() async {
    if (_aiResumeBytes == null) return;
    await PdfViewerScreen.show(
      context,
      bytes: _aiResumeBytes!,
      title: 'AI resume — ${widget.job.title}.pdf',
    );
  }

  Future<void> _downloadAiResume() async {
    if (_aiResumeBytes == null) return;
    final dir = await getTemporaryDirectory();
    final filename = 'ai_resume_job_${widget.job.id}.pdf';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(_aiResumeBytes!, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'AI Tailored Resume');
  }

  String? get _additionalInfo {
    final v = _additionalInfoController.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _generateCoverFromProfile() async {
    setState(() {
      _aiCoverState = _AiAssetState.loading;
      _aiCoverError = null;
      _aiCoverErrorCode = null;
    });
    final jobRepo = JobRepository(dio: ref.read(dioProvider));
    final result = await jobRepo.generateCoverLetter(
        widget.job.id, additionalInfo: _additionalInfo);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _aiCoverState = _AiAssetState.error;
        _aiCoverError = failure.message;
        _aiCoverErrorCode = failure.code;
      }),
      (text) {
        _coverController.text = text;
        setState(() => _aiCoverState = _AiAssetState.done);
      },
    );
  }

  Future<void> _generateCoverFromPrimary() async {
    setState(() {
      _aiCoverState = _AiAssetState.loading;
      _aiCoverError = null;
      _aiCoverErrorCode = null;
    });
    final jobRepo = JobRepository(dio: ref.read(dioProvider));
    final result = await jobRepo.generateCoverLetterFromPrimary(
        widget.job.id, additionalInfo: _additionalInfo);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _aiCoverState = _AiAssetState.error;
        _aiCoverError = failure.message;
        _aiCoverErrorCode = failure.code;
      }),
      (text) {
        _coverController.text = text;
        setState(() => _aiCoverState = _AiAssetState.done);
      },
    );
  }

  Future<void> _generateCoverWithFile() async {
    if (_coverAiFileBytes == null) return;
    setState(() {
      _aiCoverState = _AiAssetState.loading;
      _aiCoverError = null;
      _aiCoverErrorCode = null;
    });
    final jobRepo = JobRepository(dio: ref.read(dioProvider));
    final result = await jobRepo.generateCoverLetterWithFile(
      widget.job.id, _coverAiFileBytes!, _coverAiFilename ?? 'resume.pdf',
      additionalInfo: _additionalInfo);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _aiCoverState = _AiAssetState.error;
        _aiCoverError = failure.message;
        _aiCoverErrorCode = failure.code;
      }),
      (text) {
        _coverController.text = text;
        setState(() => _aiCoverState = _AiAssetState.done);
      },
    );
  }

  Future<void> _pickCoverFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true,
    );
    if (!mounted || result == null) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _uploadedCoverBytes = file.bytes;
      _uploadedCoverFilename = file.name;
    });
  }

  Future<void> _pickCoverAiFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true,
    );
    if (!mounted || result == null) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    setState(() {
      _coverAiFileBytes = file.bytes;
      _coverAiFilename = file.name;
    });
  }

  Future<void> _generateAiCoverDispatch() async {
    switch (_coverChoice) {
      case _CoverChoice.aiProfile:
        await _generateCoverFromProfile();
      case _CoverChoice.aiPrimary:
        await _generateCoverFromPrimary();
      case _CoverChoice.aiUpload:
        await _generateCoverWithFile();
      default:
        break;
    }
  }

  Future<void> _editAiResume() async {
    if (_aiResumeData == null) return;
    final result =
        await Navigator.push<AiResumeEditorResult>(
      context,
      MaterialPageRoute(
        builder: (_) => AiResumeEditorScreen(
          initialData: _aiResumeData!,
          initialBytes: _aiResumeBytes,
          jobId: widget.job.id,
          jobTitle: widget.job.title,
          initialTemplate: _aiTemplate,
          initialPhoto: _aiPhoto,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _aiResumeData = result.data;
      _aiResumeBytes = result.bytes;
      _aiTemplate = result.template;
      _aiPhoto = result.photo;
    });
  }

  void _showOverlayError(String message) {
    if (!mounted) return;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ErrorOverlay(
        message: message,
        onRemove: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    final repo = JobRepository(dio: ref.read(dioProvider));

    final String? coverLetter;
    if (_coverChoice == _CoverChoice.skip || _coverChoice == _CoverChoice.upload) {
      coverLetter = null;
    } else {
      final text = _coverController.text.trim();
      coverLetter = text.isNotEmpty ? text : null;
    }

    final result = await repo.applyToJob(
      jobId: widget.job.id,
      resumeId: _resumeChoice == _ResumeChoice.saved ? _selectedResume?.id : null,
      resumeFileBytes: switch (_resumeChoice) {
        _ResumeChoice.ai => _aiResumeBytes,
        _ResumeChoice.upload => _uploadedResumeBytes,
        _ => null,
      },
      resumeFileName: switch (_resumeChoice) {
        _ResumeChoice.ai => 'ai_resume_job_${widget.job.id}.pdf',
        _ResumeChoice.upload => _uploadedResumeFilename,
        _ => null,
      },
      coverLetterText: coverLetter,
      coverLetterFileBytes:
          _coverChoice == _CoverChoice.upload ? _uploadedCoverBytes : null,
      coverLetterFileName:
          _coverChoice == _CoverChoice.upload ? _uploadedCoverFilename : null,
    );

    if (!mounted) return;

    await result.fold(
      (failure) async {
        setState(() => _isSubmitting = false);
        // Profile below the minimum: the message says how far off it is,
        // and the job page behind shows what's missing once this closes.
        if (failure.code == 'profile_incomplete') {
          ref.invalidate(applyRequirementProvider);
        }
        _showOverlayError(failure.message);
      },
      (applicationId) async {
        // Submit screening answers if the job had questions and we got an ID.
        if (_hasScreeningQuestions && applicationId.isNotEmpty) {
          final answers = _screeningQuestions!
              .map((q) => {
                    'question_id': q.id,
                    'answer': _screeningAnswers[q.id] ?? '',
                  })
              .toList();
          final appRepo = ApplicationsRepository(dio: ref.read(dioProvider));
          await appRepo.submitScreeningAnswers(applicationId, answers);
          // Don't block success if answer submission fails — application exists.
        }
        // A good moment: maybe ask for a Play rating (after the sheet closes).
        unawaited(RatingPrompt.recordWin());
        unawaited(MetaEvents.jobApplied(widget.job.id));
        if (mounted) Navigator.pop(context, true);
      },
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
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.s12),
                child: AppSheetHandle(),
              ),
              _SheetHeader(
                job: widget.job,
                step: _step,
                labels: _stepLabels,
                onClose: () => Navigator.pop(ctx, false),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  child: AnimatedSwitcher(
                    duration: AppMotion.reduced(context)
                        ? Duration.zero
                        : AppMotion.base,
                    switchInCurve: AppMotion.enter,
                    switchOutCurve: AppMotion.exit,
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
                        2 when _hasScreeningQuestions => _ScreeningStep(
                            questions: _screeningQuestions!,
                            answers: _screeningAnswers,
                            onAnswerChanged: (qId, answer) =>
                                setState(() => _screeningAnswers[qId] = answer),
                          ),
                        0 => _ResumeStep(
                            resumeChoice: _resumeChoice,
                            selectedResume: _selectedResume,
                            resumes: resumes,
                            aiState: _aiResumeState,
                            aiError: _aiResumeError,
                            aiErrorCode: _aiResumeErrorCode,
                            onChoiceChanged: (c) => setState(() {
                              _resumeChoice = c;
                              if (c != _ResumeChoice.saved) _selectedResume = null;
                              if (c != _ResumeChoice.upload) {
                                _uploadedResumeBytes = null;
                                _uploadedResumeFilename = null;
                              }
                              if (c == _ResumeChoice.saved && _selectedResume == null && resumes.isNotEmpty) {
                                _selectedResume = resumes.firstWhere(
                                  (r) => r.isPrimary,
                                  orElse: () => resumes.first,
                                );
                              }
                            }),
                            onResumeSelected: (r) =>
                                setState(() => _selectedResume = r),
                            uploadedFilename: _uploadedResumeFilename,
                            onPickFile: _pickResumeFile,
                            onClearFile: () => setState(() {
                              _uploadedResumeBytes = null;
                              _uploadedResumeFilename = null;
                            }),
                            onGenerateAiResume: _generateAiResume,
                            onViewAiResume: _viewAiResume,
                            onDownloadAiResume: _downloadAiResume,
                            onEditAiResume: _editAiResume,
                            aiTemplateLabel: _aiTemplate.label,
                          ),
                        1 => _CoverLetterStep(
                            coverChoice: _coverChoice,
                            controller: _coverController,
                            additionalInfoController: _additionalInfoController,
                            aiState: _aiCoverState,
                            aiError: _aiCoverError,
                            aiErrorCode: _aiCoverErrorCode,
                            onChoiceChanged: (c) => setState(() {
                              final prev = _coverChoice;
                              _coverChoice = c;
                              final isAi = c == _CoverChoice.aiProfile ||
                                  c == _CoverChoice.aiUpload ||
                                  c == _CoverChoice.aiPrimary;
                              if (isAi && prev != c) {
                                _aiCoverState = _AiAssetState.idle;
                                _aiCoverError = null;
                                _aiCoverErrorCode = null;
                                _coverController.clear();
                              } else if (!isAi) {
                                _aiCoverState = _AiAssetState.idle;
                                _aiCoverError = null;
                                _aiCoverErrorCode = null;
                              }
                            }),
                            onGenerateAiCover: _generateAiCoverDispatch,
                            uploadedCoverFilename: _uploadedCoverFilename,
                            onPickCoverFile: _pickCoverFile,
                            onClearCoverFile: () => setState(() {
                              _uploadedCoverBytes = null;
                              _uploadedCoverFilename = null;
                            }),
                            coverAiFilename: _coverAiFilename,
                            onPickCoverAiFile: _pickCoverAiFile,
                          ),
                        _ => _ReviewStep(
                            job: widget.job,
                            resumeChoice: _resumeChoice,
                            selectedResume: _selectedResume,
                            uploadedResumeFilename: _uploadedResumeFilename,
                            coverChoice: _coverChoice,
                            coverText: _coverController.text,
                            uploadedCoverFilename: _uploadedCoverFilename,
                            resumeIsAiGenerated: _resumeChoice ==
                                    _ResumeChoice.ai &&
                                _aiResumeState == _AiAssetState.done,
                            coverIsAiGenerated: (_coverChoice ==
                                        _CoverChoice.aiProfile ||
                                    _coverChoice == _CoverChoice.aiUpload ||
                                    _coverChoice == _CoverChoice.aiPrimary) &&
                                _aiCoverState == _AiAssetState.done,
                          ),
                      },
                    ),
                  ),
                ),
              ),
              _BottomBar(
                step: _step,
                maxStep: _maxStep,
                canProceed: _canProceed,
                isSubmitting: _isSubmitting,
                onBack: _step > 0 && !_isSubmitting ? _back : null,
                onNext: _step < _maxStep ? (_canProceed ? _next : null) : null,
                onSubmit: _step == _maxStep && !_isSubmitting ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sheet header ──────────────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  final JobModel job;
  final int step;
  final List<String> labels;
  final VoidCallback onClose;

  const _SheetHeader({
    required this.job,
    required this.step,
    required this.labels,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24, AppSpacing.s8, AppSpacing.s12, AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Apply for this job', style: AppText.headline),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded,
                    size: 22, color: AppColors.muted),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s12),
            child: Text(
              '${job.title} · ${job.company}',
              style: AppText.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s12),
            child: _StepIndicator(step: step, labels: labels),
          ),
        ],
      ),
    );
  }
}

// ── Step indicator ────────────────────────────────────────────────────────────

/// Equal-width steps: done = `brand600` with a check, current = `brand950`
/// with its number, upcoming = outlined `borderStrong`. Connectors turn
/// `brand600` once the step before them is done.
class _StepIndicator extends StatelessWidget {
  final int step;
  final List<String> labels;
  const _StepIndicator({required this.step, required this.labels});

  @override
  Widget build(BuildContext context) {
    Widget line(bool done, bool visible) => Expanded(
          child: Container(
            height: 2,
            color: !visible
                ? Colors.transparent
                : done
                    ? AppColors.brand600
                    : AppColors.border,
          ),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    line(step >= i, i > 0),
                    _StepDot(index: i, current: step),
                    line(step > i, i < labels.length - 1),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Padding(
                  // Keeps a gap between neighbouring labels at large text.
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                  child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    style: AppText.caption.copyWith(
                      color: step == i
                          ? AppColors.title
                          : step > i
                              ? AppColors.body
                              : AppColors.muted,
                      fontWeight:
                          step == i ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int current;

  const _StepDot({required this.index, required this.current});

  @override
  Widget build(BuildContext context) {
    final done = current > index;
    final active = current == index;

    return AnimatedContainer(
      duration: AppMotion.base,
      curve: AppMotion.enter,
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? AppColors.brand600
            : active
                ? AppColors.brand950
                : AppColors.surface,
        border: Border.all(
          color: done
              ? AppColors.brand600
              : active
                  ? AppColors.brand950
                  : AppColors.borderStrong,
          width: 1.5,
        ),
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check_rounded, size: 16, color: AppColors.surface)
            : Text(
                '${index + 1}',
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: active ? AppColors.surface : AppColors.muted,
                ),
              ),
      ),
    );
  }
}

/// Step title + one line under it.
class _StepTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _StepTitle(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.title),
        const SizedBox(height: AppSpacing.s4),
        Text(subtitle, style: AppText.body.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }
}

// ── Step 1: Resume ────────────────────────────────────────────────────────────

class _ResumeStep extends StatelessWidget {
  final _ResumeChoice resumeChoice;
  final ResumeModel? selectedResume;
  final List<ResumeModel> resumes;
  final _AiAssetState aiState;
  final String? aiError;
  final String? aiErrorCode;
  final ValueChanged<_ResumeChoice> onChoiceChanged;
  final ValueChanged<ResumeModel> onResumeSelected;
  final String? uploadedFilename;
  final VoidCallback onPickFile;
  final VoidCallback onClearFile;
  final VoidCallback onGenerateAiResume;
  final VoidCallback onViewAiResume;
  final VoidCallback onDownloadAiResume;
  final VoidCallback onEditAiResume;
  final String aiTemplateLabel;

  const _ResumeStep({
    required this.resumeChoice,
    required this.selectedResume,
    required this.resumes,
    required this.aiState,
    required this.aiError,
    required this.aiErrorCode,
    required this.onChoiceChanged,
    required this.onResumeSelected,
    required this.uploadedFilename,
    required this.onPickFile,
    required this.onClearFile,
    required this.onGenerateAiResume,
    required this.onViewAiResume,
    required this.onDownloadAiResume,
    required this.onEditAiResume,
    required this.aiTemplateLabel,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = [...resumes]
      ..sort((a, b) => a.isPrimary ? -1 : (b.isPrimary ? 1 : 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepTitle('Choose your resume',
            'Pick the resume this employer will see.'),
        _ChoiceCard(
          selected: resumeChoice == _ResumeChoice.ai,
          onTap: () => onChoiceChanged(_ResumeChoice.ai),
          icon: Icons.auto_awesome_outlined,
          title: 'AI tailored resume',
          subtitle: 'Written for this job from your profile',
          ai: true,
          child: _AiResumeExpandedContent(
            aiState: aiState,
            aiError: aiError,
            errorCode: aiErrorCode,
            onGenerate: onGenerateAiResume,
            onView: onViewAiResume,
            onDownload: onDownloadAiResume,
            onEdit: onEditAiResume,
            templateLabel: aiTemplateLabel,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _ChoiceCard(
          selected: resumeChoice == _ResumeChoice.saved,
          onTap: () => onChoiceChanged(_ResumeChoice.saved),
          icon: Icons.description_outlined,
          title: 'Use a saved resume',
          subtitle: resumes.isEmpty
              ? 'No resumes uploaded yet'
              : 'Choose from your uploaded resumes',
          childPadding: resumes.isEmpty
              ? const EdgeInsets.all(AppSpacing.s16)
              : const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          child: resumes.isEmpty
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: AppColors.muted),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        'No resumes found. Upload one from your profile, or '
                        'upload a file below.',
                        style: AppText.caption.copyWith(color: AppColors.body),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    for (final r in sorted)
                      _ResumeListItem(
                        resume: r,
                        isSelected: selectedResume?.id == r.id,
                        onTap: () => onResumeSelected(r),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _ChoiceCard(
          selected: resumeChoice == _ResumeChoice.upload,
          onTap: () => onChoiceChanged(_ResumeChoice.upload),
          icon: Icons.upload_file_outlined,
          title: 'Upload from device',
          subtitle: 'PDF, DOC or DOCX',
          child: _FilePickRow(
            filename: uploadedFilename,
            pickLabel: 'Choose file',
            onPick: onPickFile,
            onClear: onClearFile,
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }
}

class _AiResumeExpandedContent extends StatelessWidget {
  final _AiAssetState aiState;
  final String? aiError;
  final String? errorCode;
  final VoidCallback onGenerate;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final VoidCallback onEdit;

  /// The PDF's template ("Minimal ATS"); changed in the editor.
  final String templateLabel;

  const _AiResumeExpandedContent({
    required this.aiState,
    required this.aiError,
    required this.errorCode,
    required this.onGenerate,
    required this.onView,
    required this.onDownload,
    required this.onEdit,
    required this.templateLabel,
  });

  @override
  Widget build(BuildContext context) {
    return switch (aiState) {
      _AiAssetState.idle => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _AiFeatureNotice(
              message:
                  'AI reads this job and writes a resume from your profile. '
                  'This uses AI credits from your plan.',
            ),
            const SizedBox(height: AppSpacing.s12),
            _AiGenerateButton(
              label: 'Generate tailored resume',
              onTap: onGenerate,
            ),
          ],
        ),
      _AiAssetState.loading => const _AiLoadingContent(
          message: 'Tailoring your resume for this job…',
          subMessage: 'This can take up to 60 seconds',
        ),
      _AiAssetState.done => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReadyRow(
              title: 'AI resume ready',
              subtitle: 'Template: $templateLabel · tap Edit to change the '
                  'look. It will be sent with your application.',
            ),
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View resume'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                _IconActionButton(
                  onPressed: onEdit,
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit',
                ),
                const SizedBox(width: AppSpacing.s8),
                _IconActionButton(
                  onPressed: onDownload,
                  icon: Icons.download_rounded,
                  tooltip: 'Download',
                ),
              ],
            ),
          ],
        ),
      _AiAssetState.error => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiErrorRow(message: aiError ?? 'Generation failed.'),
            const SizedBox(height: AppSpacing.s12),
            errorCode == 'INSUFFICIENT_CREDITS' && !paymentsEnabled
                ? const SizedBox.shrink()
                : errorCode == 'INSUFFICIENT_CREDITS'
                ? _AiGenerateButton(
                    label: 'Upgrade plan',
                    icon: Icons.workspace_premium_outlined,
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(PlansView.routePath);
                    },
                  )
                : _AiGenerateButton(
                    label: 'Try again',
                    icon: Icons.refresh_rounded,
                    onTap: onGenerate,
                  ),
          ],
        ),
    };
  }
}

/// One saved resume inside the "Use a saved resume" card.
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
          child: Row(
            children: [
              Icon(
                Icons.insert_drive_file_outlined,
                size: 20,
                color: isSelected ? AppColors.brand950 : AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  resume.displayName,
                  style: AppText.label.copyWith(
                    color: isSelected ? AppColors.brand950 : AppColors.title,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (resume.isPrimary) ...[
                const SizedBox(width: AppSpacing.s8),
                const AppStatusChip(label: 'Primary', tone: AppTone.brand),
              ],
              const SizedBox(width: AppSpacing.s12),
              _RadioDot(selected: isSelected),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Step 2: Cover letter ──────────────────────────────────────────────────────

class _CoverLetterStep extends StatelessWidget {
  final _CoverChoice coverChoice;
  final TextEditingController controller;
  final TextEditingController additionalInfoController;
  final _AiAssetState aiState;
  final String? aiError;
  final String? aiErrorCode;
  final ValueChanged<_CoverChoice> onChoiceChanged;
  final VoidCallback onGenerateAiCover;
  final String? uploadedCoverFilename;
  final VoidCallback onPickCoverFile;
  final VoidCallback onClearCoverFile;
  final String? coverAiFilename;
  final VoidCallback onPickCoverAiFile;

  const _CoverLetterStep({
    required this.coverChoice,
    required this.controller,
    required this.additionalInfoController,
    required this.aiState,
    required this.aiError,
    required this.aiErrorCode,
    required this.onChoiceChanged,
    required this.onGenerateAiCover,
    required this.uploadedCoverFilename,
    required this.onPickCoverFile,
    required this.onClearCoverFile,
    required this.coverAiFilename,
    required this.onPickCoverAiFile,
  });

  bool get _aiSelected =>
      coverChoice == _CoverChoice.aiProfile ||
      coverChoice == _CoverChoice.aiUpload ||
      coverChoice == _CoverChoice.aiPrimary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepTitle('Add a cover letter',
            'Optional. A short letter improves your chance of an interview.'),
        _ChoiceCard(
          selected: coverChoice == _CoverChoice.skip,
          onTap: () => onChoiceChanged(_CoverChoice.skip),
          icon: Icons.remove_circle_outline_rounded,
          title: 'Skip for now',
          subtitle: 'Apply without a cover letter',
        ),
        const SizedBox(height: AppSpacing.s12),
        _ChoiceCard(
          selected: coverChoice == _CoverChoice.upload,
          onTap: () => onChoiceChanged(_CoverChoice.upload),
          icon: Icons.upload_file_outlined,
          title: 'Upload cover letter',
          subtitle: 'PDF, DOC or DOCX · up to 5 MB',
          child: _FilePickRow(
            filename: uploadedCoverFilename,
            pickLabel: 'Choose file',
            onPick: onPickCoverFile,
            onClear: onClearCoverFile,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _ChoiceCard(
          selected: _aiSelected,
          // Tapping the header again must not reset the chosen AI source.
          onTap: _aiSelected
              ? null
              : () => onChoiceChanged(_CoverChoice.aiProfile),
          icon: Icons.auto_awesome_outlined,
          title: 'Write it with AI',
          subtitle: 'Tailored to this job and your profile',
          ai: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Write it from',
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  )),
              const SizedBox(height: AppSpacing.s8),
              _AiCoverSubOption(
                selected: coverChoice == _CoverChoice.aiProfile,
                label: 'My profile',
                subtitle: 'Uses the information on your profile',
                onTap: () => onChoiceChanged(_CoverChoice.aiProfile),
              ),
              const SizedBox(height: AppSpacing.s8),
              _AiCoverSubOption(
                selected: coverChoice == _CoverChoice.aiPrimary,
                label: 'My primary resume',
                subtitle: 'Uses your primary saved resume',
                onTap: () => onChoiceChanged(_CoverChoice.aiPrimary),
              ),
              const SizedBox(height: AppSpacing.s8),
              _AiCoverSubOption(
                selected: coverChoice == _CoverChoice.aiUpload,
                label: 'A resume file',
                subtitle: 'Upload a resume to write from',
                onTap: () => onChoiceChanged(_CoverChoice.aiUpload),
              ),
              if (coverChoice == _CoverChoice.aiUpload) ...[
                const SizedBox(height: AppSpacing.s12),
                _FilePickRow(
                  filename: coverAiFilename,
                  pickLabel: 'Upload resume file',
                  onPick: onPickCoverAiFile,
                ),
              ],
              const SizedBox(height: AppSpacing.s16),
              _AdditionalInfoField(
                controller: additionalInfoController,
                enabled: aiState != _AiAssetState.loading,
              ),
              const SizedBox(height: AppSpacing.s16),
              _AiCoverStateContent(
                aiState: aiState,
                aiError: aiError,
                errorCode: aiErrorCode,
                controller: controller,
                onGenerate: onGenerateAiCover,
                canGenerate: coverChoice != _CoverChoice.aiUpload ||
                    coverAiFilename != null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _ChoiceCard(
          selected: coverChoice == _CoverChoice.manual,
          onTap: () => onChoiceChanged(_CoverChoice.manual),
          icon: Icons.edit_outlined,
          title: 'Write it yourself',
          subtitle: 'Type your own cover letter',
          child: TextField(
            controller: controller,
            maxLines: 6,
            minLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body.copyWith(color: AppColors.title),
            decoration: const InputDecoration(
              hintText: 'Dear hiring manager,\n\nI am excited to apply for…',
              contentPadding: EdgeInsets.all(AppSpacing.s12),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }
}

// ── Additional information field ──────────────────────────────────────────────

class _AdditionalInfoField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;

  const _AdditionalInfoField({
    required this.controller,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                'Anything to add?',
                style: AppText.label.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            const AppStatusChip(label: 'Optional'),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLines: 3,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
          style: AppText.body.copyWith(color: AppColors.title),
          decoration: const InputDecoration(
            hintText: 'Extra context for the letter: a project, a reason '
                'you want this job…',
            contentPadding: EdgeInsets.all(AppSpacing.s12),
          ),
        ),
      ],
    );
  }
}

/// One source for the AI cover letter: a compact selectable row.
class _AiCoverSubOption extends StatelessWidget {
  final bool selected;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _AiCoverSubOption({
    required this.selected,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brand50 : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
            color: selected ? AppColors.brand600 : AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
          child: Row(
            children: [
              _RadioDot(selected: selected),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppText.label.copyWith(
                        color: selected ? AppColors.brand950 : AppColors.title,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: AppText.caption),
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

class _AiCoverStateContent extends StatelessWidget {
  final _AiAssetState aiState;
  final String? aiError;
  final String? errorCode;
  final TextEditingController controller;
  final VoidCallback onGenerate;
  final bool canGenerate;

  const _AiCoverStateContent({
    required this.aiState,
    required this.aiError,
    required this.errorCode,
    required this.controller,
    required this.onGenerate,
    required this.canGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return switch (aiState) {
      _AiAssetState.idle => canGenerate
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _AiFeatureNotice(
                  message:
                      'AI writes a cover letter for this job from the source '
                      'you picked. This uses AI credits from your plan.',
                ),
                const SizedBox(height: AppSpacing.s12),
                _AiGenerateButton(
                  label: 'Write cover letter',
                  onTap: onGenerate,
                ),
              ],
            )
          : const SizedBox.shrink(),
      _AiAssetState.loading => const _AiLoadingContent(
          message: 'Writing your cover letter…',
          subMessage: 'This can take up to 60 seconds',
        ),
      _AiAssetState.done => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_outlined,
                    size: 16, color: AppColors.brand600),
                const SizedBox(width: AppSpacing.s8),
                Flexible(
                  child: Text(
                    'Written by AI. Edit it before you apply.',
                    style: AppText.caption.copyWith(color: AppColors.brand700),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            TextField(
              controller: controller,
              maxLines: 8,
              minLines: 5,
              textCapitalization: TextCapitalization.sentences,
              style: AppText.body.copyWith(color: AppColors.title),
              decoration: const InputDecoration(
                hintText: 'Your cover letter will appear here…',
                contentPadding: EdgeInsets.all(AppSpacing.s12),
              ),
            ),
          ],
        ),
      _AiAssetState.error => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AiErrorRow(message: aiError ?? 'Generation failed.'),
            const SizedBox(height: AppSpacing.s12),
            errorCode == 'INSUFFICIENT_CREDITS' && !paymentsEnabled
                ? const SizedBox.shrink()
                : errorCode == 'INSUFFICIENT_CREDITS'
                ? _AiGenerateButton(
                    label: 'Upgrade plan',
                    icon: Icons.workspace_premium_outlined,
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(PlansView.routePath);
                    },
                  )
                : _AiGenerateButton(
                    label: 'Try again',
                    icon: Icons.refresh_rounded,
                    onTap: onGenerate,
                  ),
          ],
        ),
    };
  }
}

// ── Step 3: Screening questions ───────────────────────────────────────────────

class _ScreeningStep extends StatelessWidget {
  final List<ScreeningQuestion> questions;
  final Map<int, String> answers;
  final void Function(int questionId, String answer) onAnswerChanged;

  const _ScreeningStep({
    required this.questions,
    required this.answers,
    required this.onAnswerChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepTitle('Screening questions',
            'The employer asks these before reviewing your application.'),
        ...questions.map((q) => _QuestionCard(
              key: ValueKey('q-${q.id}'),
              question: q,
              answer: answers[q.id] ?? '',
              onChanged: (v) => onAnswerChanged(q.id, v),
            )),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final ScreeningQuestion question;
  final String answer;
  final ValueChanged<String> onChanged;

  const _QuestionCard({
    super.key,
    required this.question,
    required this.answer,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  question.questionText,
                  style: AppText.body.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (question.isRequired) ...[
                const SizedBox(width: AppSpacing.s8),
                const AppStatusChip(label: 'Required'),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return switch (question.questionType) {
      'yes_no' => _YesNoInput(answer: answer, onChanged: onChanged),
      'multiple_choice' => _ChoiceInput(
          options: question.multipleChoiceOptions,
          answer: answer,
          multiSelect: false,
          onChanged: onChanged,
        ),
      'checkbox' => _ChoiceInput(
          options: question.multipleChoiceOptions,
          answer: answer,
          multiSelect: true,
          onChanged: onChanged,
        ),
      _ => _TextInput(answer: answer, onChanged: onChanged),
    };
  }
}

/// Free-text answer. Keeps ONE controller for its lifetime (a new controller
/// on every rebuild used to reset the cursor while typing).
class _TextInput extends StatefulWidget {
  final String answer;
  final ValueChanged<String> onChanged;
  const _TextInput({required this.answer, required this.onChanged});

  @override
  State<_TextInput> createState() => _TextInputState();
}

class _TextInputState extends State<_TextInput> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.answer);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      onChanged: widget.onChanged,
      maxLines: 3,
      minLines: 2,
      textCapitalization: TextCapitalization.sentences,
      style: AppText.body.copyWith(color: AppColors.title),
      decoration: const InputDecoration(
        hintText: 'Type your answer…',
        contentPadding: EdgeInsets.all(AppSpacing.s12),
      ),
    );
  }
}

class _YesNoInput extends StatelessWidget {
  final String answer;
  final ValueChanged<String> onChanged;
  const _YesNoInput({required this.answer, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final opt in const ['Yes', 'No']) ...[
          SizedBox(
            height: 44,
            child: FilterPill(
              label: opt,
              selected: answer == opt,
              onTap: () => onChanged(opt),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
      ],
    );
  }
}

class _ChoiceInput extends StatelessWidget {
  final List<String> options;
  final String answer;
  final bool multiSelect;
  final ValueChanged<String> onChanged;

  const _ChoiceInput({
    required this.options,
    required this.answer,
    required this.multiSelect,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = answer.isEmpty
        ? <String>{}
        : answer.split(',').map((s) => s.trim()).toSet();

    return Column(
      children: options.map((opt) {
        final isSelected = selected.contains(opt);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: Material(
            color: isSelected ? AppColors.brand50 : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
              side: BorderSide(
                color: isSelected ? AppColors.brand600 : AppColors.borderStrong,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (multiSelect) {
                  final next = Set<String>.from(selected);
                  if (isSelected) {
                    next.remove(opt);
                  } else {
                    next.add(opt);
                  }
                  onChanged(next.join(', '));
                } else {
                  onChanged(opt);
                }
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
                  child: Row(
                    children: [
                      multiSelect
                          ? Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: isSelected
                                    ? AppColors.brand950
                                    : AppColors.surface,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.brand950
                                      : AppColors.borderStrong,
                                  width: 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded,
                                      size: 14, color: AppColors.surface)
                                  : null,
                            )
                          : _RadioDot(selected: isSelected),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Text(
                          opt,
                          style: AppText.label.copyWith(
                            color: isSelected
                                ? AppColors.brand950
                                : AppColors.title,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Step 4: Review ────────────────────────────────────────────────────────────

class _ReviewStep extends StatelessWidget {
  final JobModel job;
  final _ResumeChoice resumeChoice;
  final ResumeModel? selectedResume;
  final String? uploadedResumeFilename;
  final _CoverChoice coverChoice;
  final String coverText;
  final String? uploadedCoverFilename;
  final bool resumeIsAiGenerated;
  final bool coverIsAiGenerated;

  const _ReviewStep({
    required this.job,
    required this.resumeChoice,
    required this.selectedResume,
    required this.uploadedResumeFilename,
    required this.coverChoice,
    required this.coverText,
    required this.uploadedCoverFilename,
    required this.resumeIsAiGenerated,
    required this.coverIsAiGenerated,
  });

  @override
  Widget build(BuildContext context) {
    final resumeLabel = switch (resumeChoice) {
      _ResumeChoice.skip => 'Using your profile information',
      _ResumeChoice.ai =>
        resumeIsAiGenerated ? 'AI tailored resume' : 'AI resume (not ready)',
      _ResumeChoice.saved => selectedResume?.displayName ?? '—',
      _ResumeChoice.upload => uploadedResumeFilename ?? '—',
    };
    final resumeSub = switch (resumeChoice) {
      _ResumeChoice.skip => 'No resume attached',
      _ResumeChoice.ai => 'Written for this job',
      _ResumeChoice.saved => 'Your saved resume',
      _ResumeChoice.upload => 'Uploaded from your device',
    };

    final coverLabel = switch (coverChoice) {
      _CoverChoice.skip => 'No cover letter',
      _CoverChoice.upload => uploadedCoverFilename ?? 'Uploaded file',
      _CoverChoice.manual => coverText.isNotEmpty
          ? '"${coverText.substring(0, coverText.length.clamp(0, 55))}…"'
          : 'Written by you (empty)',
      _CoverChoice.aiProfile ||
      _CoverChoice.aiUpload ||
      _CoverChoice.aiPrimary =>
        coverIsAiGenerated ? 'AI cover letter' : 'AI cover letter (not ready)',
    };
    final coverSub = switch (coverChoice) {
      _CoverChoice.skip => 'Skipped',
      _CoverChoice.upload => 'Uploaded file',
      _CoverChoice.manual => 'Written by you',
      _CoverChoice.aiProfile => 'Written from your profile',
      _CoverChoice.aiUpload => 'Written from the resume you uploaded',
      _CoverChoice.aiPrimary => 'Written from your primary resume',
    };

    final bool hasAiContent = resumeIsAiGenerated || coverIsAiGenerated;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepTitle('Review your application',
            'Check the details, then send it.'),
        AppCard(
          child: Row(
            children: [
              JobCompanyLogo(url: job.companyLogoUrl, name: job.company),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: AppText.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${job.company} · ${job.location}',
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        _ReviewRow(
          icon: Icons.description_outlined,
          label: 'Resume',
          value: resumeLabel,
          subtitle: resumeSub,
          showAiBadge: resumeIsAiGenerated,
        ),
        const SizedBox(height: AppSpacing.s12),
        _ReviewRow(
          icon: Icons.mail_outline_rounded,
          label: 'Cover letter',
          value: coverLabel,
          subtitle: coverSub,
          showAiBadge: coverIsAiGenerated,
        ),
        const SizedBox(height: AppSpacing.s16),
        if (hasAiContent) ...[
          const _NoteRow(
            icon: Icons.auto_awesome_outlined,
            text: 'This application includes content written by AI.',
          ),
          const SizedBox(height: AppSpacing.s8),
        ],
        const _NoteRow(
          icon: Icons.info_outline_rounded,
          text: 'Track this application any time in Applied jobs.',
        ),
        const SizedBox(height: AppSpacing.s16),
      ],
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
    return AppCard(
      child: Row(
        children: [
          AppIconTile(icon),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: AppText.micro.copyWith(letterSpacing: 0.6),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        style: AppText.label.copyWith(
                          color: AppColors.title,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showAiBadge) ...[
                      const SizedBox(width: AppSpacing.s8),
                      const _AiBadge(),
                    ],
                  ],
                ),
                Text(subtitle, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quiet note under the review: muted icon + caption, no box.
class _NoteRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _NoteRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: AppColors.muted),
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(child: Text(text, style: AppText.caption)),
      ],
    );
  }
}

// ── Bottom bar ────────────────────────────────────────────────────────────────

/// One primary action per step: "Next" (disabled until the step is done)
/// or "Submit application"; "Back" is the secondary button.
class _BottomBar extends StatelessWidget {
  final int step;
  final int maxStep;
  final bool canProceed;
  final bool isSubmitting;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final VoidCallback? onSubmit;

  const _BottomBar({
    required this.step,
    required this.maxStep,
    required this.canProceed,
    required this.isSubmitting,
    this.onBack,
    this.onNext,
    this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isLast = step >= maxStep;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24, AppSpacing.s12, AppSpacing.s24, AppSpacing.s12),
          child: Row(
            children: [
              if (step > 0) ...[
                OutlinedButton(
                  onPressed: onBack,
                  child: const Text('Back'),
                ),
                const SizedBox(width: AppSpacing.s12),
              ],
              Expanded(
                child: isLast
                    ? FilledButton(
                        onPressed: onSubmit,
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: AppColors.surface,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Submit application'),
                      )
                    : FilledButton.icon(
                        onPressed: canProceed ? onNext : null,
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: const Text('Next'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Choice card ───────────────────────────────────────────────────────────────

/// A selectable option (design system: selected = `brand50` header,
/// `brand600` border, `brand950` text). When selected, [child] opens below
/// the header on `surface`.
class _ChoiceCard extends StatelessWidget {
  final bool selected;
  final VoidCallback? onTap;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool ai;
  final Widget? child;
  final EdgeInsetsGeometry childPadding;

  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.ai = false,
    this.child,
    this.childPadding = const EdgeInsets.all(AppSpacing.s16),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.base,
      curve: AppMotion.enter,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: selected ? AppColors.brand600 : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: AppRadius.lgAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: selected ? AppColors.brand50 : AppColors.surface,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Row(
                    children: [
                      AppIconTile(
                        icon,
                        background:
                            selected ? AppColors.surface : AppColors.sunken,
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    style: AppText.body.copyWith(
                                      color: selected
                                          ? AppColors.brand950
                                          : AppColors.title,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (ai) ...[
                                  const SizedBox(width: AppSpacing.s8),
                                  const _AiBadge(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: AppText.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      _RadioDot(selected: selected),
                    ],
                  ),
                ),
              ),
            ),
            if (selected && child != null) ...[
              const Divider(height: 1),
              Padding(padding: childPadding, child: child),
            ],
          ],
        ),
      ),
    );
  }
}

/// Picked-file row (file tile, name, Change, remove) or a "Choose file"
/// outlined button when nothing is picked yet.
class _FilePickRow extends StatelessWidget {
  final String? filename;
  final String pickLabel;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _FilePickRow({
    required this.filename,
    required this.pickLabel,
    required this.onPick,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    if (filename == null) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(Icons.attach_file_rounded, size: 18),
        label: Text(pickLabel),
      );
    }
    return Row(
      children: [
        const AppIconTile(Icons.insert_drive_file_outlined),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Text(
            filename!,
            style: AppText.label.copyWith(color: AppColors.title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: onPick,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
          ),
          child: const Text('Change'),
        ),
        if (onClear != null)
          IconButton(
            onPressed: onClear,
            tooltip: 'Remove file',
            icon: const Icon(Icons.close_rounded,
                size: 20, color: AppColors.muted),
          ),
      ],
    );
  }
}

/// "Ready" line: success check in a `mint50` circle + title + caption.
class _ReadyRow extends StatelessWidget {
  final String title;
  final String subtitle;
  const _ReadyRow({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppColors.mint50,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded,
              color: AppColors.success, size: 20),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.label.copyWith(
                  color: AppColors.successText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(subtitle, style: AppText.caption),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Radio dot ─────────────────────────────────────────────────────────────────

class _RadioDot extends StatelessWidget {
  final bool selected;
  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(
          color: selected ? AppColors.brand950 : AppColors.borderStrong,
          width: selected ? 6 : 1.5,
        ),
      ),
    );
  }
}

// ── AI shared widgets ─────────────────────────────────────────────────────────

/// 48×48 secondary icon button (outlined, like the theme's OutlinedButton).
class _IconActionButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String tooltip;

  const _IconActionButton({
    required this.onPressed,
    required this.icon,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          maximumSize: const Size(48, 48),
          padding: EdgeInsets.zero,
        ),
        child: Icon(icon, size: 20, color: AppColors.title),
      ),
    );
  }
}

/// Small "AI" tag: `brand950` with `mint200` text (mint only on teal).
class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: const BoxDecoration(
        color: AppColors.brand950,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 10, color: AppColors.mint200),
          const SizedBox(width: 2),
          Text('AI', style: AppText.micro.copyWith(color: AppColors.mint200)),
        ],
      ),
    );
  }
}

/// What the AI will do and that it costs credits: neutral note.
class _AiFeatureNotice extends StatelessWidget {
  final String message;
  const _AiFeatureNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.auto_awesome_outlined,
                size: 16, color: AppColors.brand600),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              message,
              style: AppText.caption.copyWith(color: AppColors.body),
            ),
          ),
        ],
      ),
    );
  }
}

/// The step's main AI action: themed primary button with an icon.
class _AiGenerateButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData icon;

  const _AiGenerateButton({
    required this.label,
    required this.onTap,
    this.icon = Icons.auto_awesome,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.brand600,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            message,
            style: AppText.label.copyWith(
              color: AppColors.title,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(subMessage, style: AppText.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _AiErrorRow extends StatelessWidget {
  final String message;
  const _AiErrorRow({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline_rounded,
                size: 18, color: AppColors.errorText),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              message,
              style: AppText.caption.copyWith(color: AppColors.errorText),
            ),
          ),
        ],
      ),
    );
  }
}

/// Error toast shown over the sheet when submitting fails (design system:
/// Toast — `surface`, `radius-md`, `shadow-float`, status icon in a soft
/// circle). Slides up 12px and fades; stays 3.5 s.
class _ErrorOverlay extends StatefulWidget {
  final String message;
  final VoidCallback onRemove;

  const _ErrorOverlay({required this.message, required this.onRemove});

  @override
  State<_ErrorOverlay> createState() => _ErrorOverlayState();
}

class _ErrorOverlayState extends State<_ErrorOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: AppMotion.slow);
    _opacity = CurvedAnimation(parent: _ctrl, curve: AppMotion.enter);
    _slide = Tween(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: AppMotion.enter));
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 3500), _dismiss);
  }

  void _dismiss() {
    if (!mounted) return;
    _ctrl.reverse().then((_) => widget.onRemove());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.s24;
    return Positioned(
      bottom: bottom,
      left: AppSpacing.s16,
      right: AppSpacing.s16,
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.mdAll,
                boxShadow: AppShadows.float,
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: AppColors.errorSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.priority_high_rounded,
                        size: 18, color: AppColors.errorText),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      widget.message,
                      style: AppText.label.copyWith(color: AppColors.title),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
