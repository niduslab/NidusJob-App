import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/screening_question_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/ai_resume_editor_screen.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/pdf_viewer_screen.dart';
import 'package:path_provider/path_provider.dart';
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
      ? ['Resume', 'Cover Letter', 'Screening', 'Review']
      : ['Resume', 'Cover Letter', 'Review'];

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
    final pdfResult = await jobRepo.renderResumePdf(_aiResumeData!);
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
      title: 'AI Resume — ${widget.job.title}.pdf',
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
        await Navigator.push<({Map<String, dynamic> data, Uint8List bytes})>(
      context,
      MaterialPageRoute(
        builder: (_) => AiResumeEditorScreen(
          initialData: _aiResumeData!,
          initialBytes: _aiResumeBytes,
          jobId: widget.job.id,
          jobTitle: widget.job.title,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _aiResumeData = result.data;
      _aiResumeBytes = result.bytes;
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
                labels: _stepLabels,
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
          _StepIndicator(step: step, labels: labels),
        ],
      ),
    );
  }
}

// ── Step Indicator ─────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  final int step;
  final List<String> labels;
  const _StepIndicator({required this.step, required this.labels});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < labels.length; i++) ...[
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
          _StepDot(index: i, current: step, label: labels[i]),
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
          'Select or upload a resume to submit your application',
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
        const SizedBox(height: 20),
        _AiResumeCard(
          selected: resumeChoice == _ResumeChoice.ai,
          aiState: aiState,
          aiError: aiError,
          aiErrorCode: aiErrorCode,
          onTap: () => onChoiceChanged(_ResumeChoice.ai),
          onGenerate: onGenerateAiResume,
          onView: onViewAiResume,
          onDownload: onDownloadAiResume,
          onEdit: onEditAiResume,
        ),
        const SizedBox(height: 12),
        _SavedResumeCard(
          resumeChoice: resumeChoice,
          selectedResume: selectedResume,
          resumes: [...resumes]..sort((a, b) => a.isPrimary ? -1 : (b.isPrimary ? 1 : 0)),
          onTap: () => onChoiceChanged(_ResumeChoice.saved),
          onResumeSelected: onResumeSelected,
        ),
        const SizedBox(height: 12),
        _UploadResumeCard(
          selected: resumeChoice == _ResumeChoice.upload,
          uploadedFilename: uploadedFilename,
          onTap: () => onChoiceChanged(_ResumeChoice.upload),
          onPickFile: onPickFile,
          onClearFile: onClearFile,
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
  final String? aiErrorCode;
  final VoidCallback onTap;
  final VoidCallback onGenerate;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final VoidCallback onEdit;

  const _AiResumeCard({
    required this.selected,
    required this.aiState,
    required this.aiError,
    required this.aiErrorCode,
    required this.onTap,
    required this.onGenerate,
    required this.onView,
    required this.onDownload,
    required this.onEdit,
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
                              const Flexible(
                                child: Text(
                                  'Generate AI Tailored Resume',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const _AiBadge(),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Optimized specifically for this job',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9EA3AE),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                  errorCode: aiErrorCode,
                  onGenerate: onGenerate,
                  onView: onView,
                  onDownload: onDownload,
                  onEdit: onEdit,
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
  final String? errorCode;
  final VoidCallback onGenerate;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final VoidCallback onEdit;

  const _AiResumeExpandedContent({
    required this.aiState,
    required this.aiError,
    required this.errorCode,
    required this.onGenerate,
    required this.onView,
    required this.onDownload,
    required this.onEdit,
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
      _AiAssetState.done => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check_circle_rounded,
                      color: Colors.green.shade600, size: 18),
                ),
                const SizedBox(width: 10),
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
                        'Will be submitted with your application',
                        style: TextStyle(fontSize: 11, color: AppColors.grey500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('View Resume'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      textStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _IconActionButton(
                  onPressed: onEdit,
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit',
                ),
                const SizedBox(width: 8),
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
            const SizedBox(height: 10),
            errorCode == 'INSUFFICIENT_CREDITS'
                ? _AiGenerateButton(
                    label: 'Upgrade Plan',
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(PlansView.routePath);
                    },
                  )
                : _AiGenerateButton(
                    label: 'Try Again',
                    onTap: onGenerate,
                  ),
          ],
        ),
    };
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

// ── Upload Resume Card ─────────────────────────────────────────────────────────

class _UploadResumeCard extends StatelessWidget {
  final bool selected;
  final String? uploadedFilename;
  final VoidCallback onTap;
  final VoidCallback onPickFile;
  final VoidCallback onClearFile;

  const _UploadResumeCard({
    required this.selected,
    required this.uploadedFilename,
    required this.onTap,
    required this.onPickFile,
    required this.onClearFile,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = uploadedFilename != null;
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
                        Icons.upload_file_outlined,
                        size: 20,
                        color: selected ? AppColors.primary : AppColors.grey400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Upload from Device',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PDF, DOC or DOCX',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF9EA3AE)),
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
                  height: 1,
                  color: AppColors.primary.withValues(alpha: 0.12)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: hasFile
                    ? Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.insert_drive_file_outlined,
                                size: 18, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              uploadedFilename!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF2D3A50),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onPickFile,
                            child: Text(
                              'Change',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: onClearFile,
                            child: Icon(Icons.close_rounded,
                                size: 18, color: AppColors.grey400),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: onPickFile,
                          icon: const Icon(Icons.attach_file_rounded, size: 16),
                          label: const Text('Choose File'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                                color: AppColors.primary.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            textStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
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
        _UploadCoverCard(
          selected: coverChoice == _CoverChoice.upload,
          uploadedFilename: uploadedCoverFilename,
          onTap: () => onChoiceChanged(_CoverChoice.upload),
          onPickFile: onPickCoverFile,
          onClearFile: onClearCoverFile,
        ),
        const SizedBox(height: 12),
        _AiCoverCard(
          coverChoice: coverChoice,
          aiState: aiState,
          aiError: aiError,
          aiErrorCode: aiErrorCode,
          controller: controller,
          additionalInfoController: additionalInfoController,
          onTapCard: () => onChoiceChanged(_CoverChoice.aiProfile),
          onSubChoiceChanged: onChoiceChanged,
          onGenerate: onGenerateAiCover,
          coverAiFilename: coverAiFilename,
          onPickCoverAiFile: onPickCoverAiFile,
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

// ── Upload Cover Card ──────────────────────────────────────────────────────────

class _UploadCoverCard extends StatelessWidget {
  final bool selected;
  final String? uploadedFilename;
  final VoidCallback onTap;
  final VoidCallback onPickFile;
  final VoidCallback onClearFile;

  const _UploadCoverCard({
    required this.selected,
    required this.uploadedFilename,
    required this.onTap,
    required this.onPickFile,
    required this.onClearFile,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = uploadedFilename != null;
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
                        Icons.upload_file_outlined,
                        size: 20,
                        color: selected ? AppColors.primary : AppColors.grey400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Upload Cover Letter',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PDF, DOC or DOCX · max 5 MB',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF9EA3AE)),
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
                  height: 1,
                  color: AppColors.primary.withValues(alpha: 0.12)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: hasFile
                    ? Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.insert_drive_file_outlined,
                                size: 18, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              uploadedFilename!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF2D3A50),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onPickFile,
                            child: Text('Change',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary)),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: onClearFile,
                            child: Icon(Icons.close_rounded,
                                size: 18, color: AppColors.grey400),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: onPickFile,
                          icon: const Icon(Icons.attach_file_rounded, size: 16),
                          label: const Text('Choose File'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                                color: AppColors.primary.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            textStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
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

// ── AI Cover Letter Card ───────────────────────────────────────────────────────

class _AiCoverCard extends StatelessWidget {
  final _CoverChoice coverChoice;
  final _AiAssetState aiState;
  final String? aiError;
  final String? aiErrorCode;
  final TextEditingController controller;
  final TextEditingController additionalInfoController;
  final VoidCallback onTapCard;
  final ValueChanged<_CoverChoice> onSubChoiceChanged;
  final VoidCallback onGenerate;
  final String? coverAiFilename;
  final VoidCallback onPickCoverAiFile;

  const _AiCoverCard({
    required this.coverChoice,
    required this.aiState,
    required this.aiError,
    required this.aiErrorCode,
    required this.controller,
    required this.additionalInfoController,
    required this.onTapCard,
    required this.onSubChoiceChanged,
    required this.onGenerate,
    required this.coverAiFilename,
    required this.onPickCoverAiFile,
  });

  bool get _isSelected =>
      coverChoice == _CoverChoice.aiProfile ||
      coverChoice == _CoverChoice.aiUpload ||
      coverChoice == _CoverChoice.aiPrimary;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isSelected ? AppColors.primary : const Color(0xFFE8EDF5),
          width: _isSelected ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: _isSelected ? null : onTapCard,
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
                              const Flexible(
                                child: Text(
                                  'Generate with AI',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RadioDot(selected: _isSelected),
                  ],
                ),
              ),
            ),
            if (_isSelected) ...[
              Container(
                height: 1,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sub-mode selector
                    _AiCoverSubOption(
                      selected: coverChoice == _CoverChoice.aiProfile,
                      label: 'From My Profile',
                      subtitle: 'Uses your saved profile information',
                      onTap: () => onSubChoiceChanged(_CoverChoice.aiProfile),
                    ),
                    const SizedBox(height: 8),
                    _AiCoverSubOption(
                      selected: coverChoice == _CoverChoice.aiPrimary,
                      label: 'From My Primary Resume',
                      subtitle: 'Uses your primary saved resume',
                      onTap: () => onSubChoiceChanged(_CoverChoice.aiPrimary),
                    ),
                    const SizedBox(height: 8),
                    _AiCoverSubOption(
                      selected: coverChoice == _CoverChoice.aiUpload,
                      label: 'From an Uploaded Resume',
                      subtitle: 'Upload a resume file to generate from',
                      onTap: () => onSubChoiceChanged(_CoverChoice.aiUpload),
                    ),
                    if (coverChoice == _CoverChoice.aiUpload) ...[
                      const SizedBox(height: 10),
                      coverAiFilename != null
                          ? Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                      Icons.insert_drive_file_outlined,
                                      size: 16,
                                      color: AppColors.primary),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    coverAiFilename!,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF2D3A50)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: onPickCoverAiFile,
                                  child: Text('Change',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary)),
                                ),
                              ],
                            )
                          : OutlinedButton.icon(
                              onPressed: onPickCoverAiFile,
                              icon: const Icon(Icons.attach_file_rounded,
                                  size: 15),
                              label: const Text('Upload Resume File'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: BorderSide(
                                    color:
                                        AppColors.primary.withValues(alpha: 0.4)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                    ],
                    const SizedBox(height: 14),
                    // Additional Information field
                    _AdditionalInfoField(
                      controller: additionalInfoController,
                      enabled: aiState != _AiAssetState.loading,
                    ),
                    const SizedBox(height: 14),
                    // Generation state content
                    _AiCoverStateContent(
                      aiState: aiState,
                      aiError: aiError,
                      errorCode: aiErrorCode,
                      controller: controller,
                      onGenerate: onGenerate,
                      canGenerate: coverChoice != _CoverChoice.aiUpload ||
                          coverAiFilename != null,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Additional Information field ──────────────────────────────────────────────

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
            const Flexible(
              child: Text(
                'Additional Information',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.grey200,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Optional',
                style: TextStyle(fontSize: 10, color: AppColors.grey500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLines: 3,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText:
                'Any extra context you\'d like included in your cover letter…',
            hintStyle:
                const TextStyle(fontSize: 12, color: AppColors.grey400),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
            ),
          ),
          style: const TextStyle(fontSize: 13, color: AppColors.textDark),
        ),
      ],
    );
  }
}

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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? AppColors.primary.withValues(alpha: 0.06)
              : const Color(0xFFF8FAFC),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.3)
                : const Color(0xFFE8EDF5),
          ),
        ),
        child: Row(
          children: [
            _RadioDot(selected: selected),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primary : AppColors.textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF9EA3AE)),
                  ),
                ],
              ),
            ),
          ],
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
                      'AI will write a tailored cover letter from your resume/profile. This uses AI credits from your subscription.',
                ),
                const SizedBox(height: 12),
                _AiGenerateButton(
                  label: 'Generate Cover Letter',
                  onTap: onGenerate,
                ),
              ],
            )
          : const SizedBox.shrink(),
      _AiAssetState.loading => const _AiLoadingContent(
          message: 'Generating your cover letter…',
          subMessage: 'This may take up to 60 seconds',
        ),
      _AiAssetState.done => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'AI generated — you may edit before submitting',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.primary.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                    fontSize: 13, color: AppColors.grey400, height: 1.5),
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
            errorCode == 'INSUFFICIENT_CREDITS'
                ? _AiGenerateButton(
                    label: 'Upgrade Plan',
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(PlansView.routePath);
                    },
                  )
                : _AiGenerateButton(label: 'Try Again', onTap: onGenerate),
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

// ── Step 3: Screening Questions ────────────────────────────────────────────────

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
        const Text(
          'Screening Questions',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'The employer requires answers to these questions',
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
        const SizedBox(height: 20),
        ...questions.map((q) => _QuestionCard(
              question: q,
              answer: answers[q.id] ?? '',
              onChanged: (v) => onAnswerChanged(q.id, v),
            )),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final ScreeningQuestion question;
  final String answer;
  final ValueChanged<String> onChanged;

  const _QuestionCard({
    required this.question,
    required this.answer,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  question.questionText,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                    height: 1.4,
                  ),
                ),
              ),
              if (question.isRequired)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Required',
                    style: TextStyle(fontSize: 10, color: Colors.red),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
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

class _TextInput extends StatelessWidget {
  final String answer;
  final ValueChanged<String> onChanged;
  const _TextInput({required this.answer, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: TextEditingController(text: answer),
      onChanged: onChanged,
      maxLines: 3,
      minLines: 2,
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: 'Type your answer…',
        hintStyle: TextStyle(fontSize: 13, color: AppColors.grey400),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.grey300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.grey300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primary),
        ),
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
      children: ['Yes', 'No'].map((opt) {
        final selected = answer == opt;
        return Padding(
          padding: const EdgeInsets.only(right: 10),
          child: GestureDetector(
            onTap: () => onChanged(opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.grey300,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Text(
                opt,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.primary : AppColors.grey600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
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
        return GestureDetector(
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
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color:
                    isSelected ? AppColors.primary : AppColors.grey300,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: multiSelect
                        ? BoxShape.rectangle
                        : BoxShape.circle,
                    borderRadius:
                        multiSelect ? BorderRadius.circular(4) : null,
                    color: isSelected ? AppColors.primary : Colors.white,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.grey400,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check,
                          size: 12, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    opt,
                    style: TextStyle(
                      fontSize: 13,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textDark,
                      fontWeight: isSelected
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Step 4: Review ─────────────────────────────────────────────────────────────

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
      _ResumeChoice.skip => 'Using Profile Information',
      _ResumeChoice.ai =>
        resumeIsAiGenerated ? 'AI Tailored Resume' : 'AI Resume (pending)',
      _ResumeChoice.saved => selectedResume?.displayName ?? '—',
      _ResumeChoice.upload => uploadedResumeFilename ?? '—',
    };
    final resumeSub = switch (resumeChoice) {
      _ResumeChoice.skip => 'No resume attached',
      _ResumeChoice.ai => 'Generated specifically for this job',
      _ResumeChoice.saved => 'Your saved resume',
      _ResumeChoice.upload => 'Uploaded from device',
    };

    final coverLabel = switch (coverChoice) {
      _CoverChoice.skip => 'No Cover Letter',
      _CoverChoice.upload => uploadedCoverFilename ?? 'Uploaded File',
      _CoverChoice.manual => coverText.isNotEmpty
          ? '"${coverText.substring(0, coverText.length.clamp(0, 55))}…"'
          : 'Manual (empty)',
      _CoverChoice.aiProfile ||
      _CoverChoice.aiUpload ||
      _CoverChoice.aiPrimary =>
        coverIsAiGenerated ? 'AI Generated Cover Letter' : 'AI (pending)',
    };
    final coverSub = switch (coverChoice) {
      _CoverChoice.skip => 'Skipped',
      _CoverChoice.upload => 'Uploaded file',
      _CoverChoice.manual => 'Written manually',
      _CoverChoice.aiProfile => 'Generated from your profile',
      _CoverChoice.aiUpload => 'Generated from uploaded resume',
      _CoverChoice.aiPrimary => 'Generated from primary resume',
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
            if (step < maxStep)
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
    return Container(
      height: 40,
      width: 40,
      decoration: BoxDecoration(
        border:
            Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: AppColors.primary),
        tooltip: tooltip,
        padding: EdgeInsets.zero,
      ),
    );
  }
}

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
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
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
    final bottom = MediaQuery.paddingOf(context).bottom + 24;
    return Positioned(
      bottom: bottom,
      left: 16,
      right: 16,
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4)),
                ],
              ),
              child: Text(
                widget.message,
                style:
                    const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
