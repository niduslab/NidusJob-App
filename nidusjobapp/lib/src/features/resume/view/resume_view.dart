import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/resume/repository/resume_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/pdf_viewer_screen.dart';
import 'package:nidusjob_mobile/src/features/resume/view/ats_report_sheet.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ResumeView extends ConsumerWidget {
  const ResumeView({super.key});

  static const routePath = '/resumes';
  static const _maxSlots = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(resumeProvider);
    final resumes = state.asData?.value ?? [];
    final isLoading = state.isLoading;
    final firstLoad = isLoading && !state.hasValue;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppHeader(
        title: 'My resumes',
        showBell: false,
        actions: [
          if (isLoading && !firstLoad)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.s16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: AppColors.brand600, strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: state.hasError && !state.hasValue
          ? AppErrorState(
              message: "We couldn't load your resumes. Check your "
                  'connection and try again.',
              onRetry: () => ref.invalidate(resumeProvider),
            )
          : RefreshIndicator(
              color: AppColors.brand950,
              onRefresh: () => ref.refresh(resumeProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
                    AppSpacing.s16,
                    AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
                children: [
                  const _AtsInfoBanner(),
                  const SizedBox(height: AppSpacing.s24),
                  _SectionHeader(used: resumes.length, total: _maxSlots),
                  const SizedBox(height: AppSpacing.s12),
                  ...List.generate(_maxSlots, (i) {
                    if (firstLoad) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.s12),
                        child: _ResumeCardSkeleton(),
                      );
                    }
                    final slot = i + 1;
                    final resume = resumes.cast<ResumeModel?>().firstWhere(
                        (r) => r?.slot == slot,
                        orElse: () => null);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                      child: resume != null
                          ? _ResumeCard(resume: resume)
                          : _EmptySlot(
                              slot: slot,
                              onUpload: () => _pickAndUpload(context, ref),
                            ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Future<void> _pickAndUpload(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;

    String? uploadPath = file.path;
    if (uploadPath == null) {
      final bytes = file.bytes;
      if (bytes == null) {
        if (context.mounted) _showError(context, 'Could not read the selected file');
        return;
      }
      final dir = await getTemporaryDirectory();
      final tempFile = File('${dir.path}/${file.name}');
      await tempFile.writeAsBytes(bytes);
      uploadPath = tempFile.path;
    }

    if (!context.mounted) return;
    _showLoading(context, 'Uploading resume…');

    final err = await ref.read(resumeProvider.notifier).upload(uploadPath);

    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (err == null) {
        _showSuccess(context, 'Resume uploaded successfully');
      } else {
        _showError(context, err);
      }
    }
  }
}

// ── Shared card shell ─────────────────────────────────────────────────────────

/// Design-system card: `surface` + border + `shadow-card`, `radius-lg`.
BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      border: Border.all(color: AppColors.border),
      boxShadow: AppShadows.card,
    );

// ── ATS info banner ───────────────────────────────────────────────────────────

class _AtsInfoBanner extends StatelessWidget {
  const _AtsInfoBanner();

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
            child: Icon(Icons.info_outline_rounded,
                size: 18, color: AppColors.brand600),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'ATS score',
                    style: AppText.caption.copyWith(
                      color: AppColors.title,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(
                    text: ' shows how well software used by employers can '
                        'read your resume. Keep your primary resume above '
                        '75% for the best results.',
                  ),
                ],
              ),
              style: AppText.caption.copyWith(color: AppColors.body),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final int used;
  final int total;
  const _SectionHeader({required this.used, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Saved resumes', style: AppText.title),
            const SizedBox(width: AppSpacing.s8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8, vertical: 2),
              decoration: const BoxDecoration(
                color: AppColors.sunken,
                borderRadius: AppRadius.fullAll,
              ),
              child: Text(
                '$used/$total used',
                style: AppText.caption.copyWith(
                  color: AppColors.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          'Set one resume as primary to apply in one tap.',
          style: AppText.caption,
        ),
      ],
    );
  }
}

// ── Resume card ───────────────────────────────────────────────────────────────

class _ResumeCard extends ConsumerStatefulWidget {
  final ResumeModel resume;
  const _ResumeCard({required this.resume});

  @override
  ConsumerState<_ResumeCard> createState() => _ResumeCardState();
}

class _ResumeCardState extends ConsumerState<_ResumeCard> {
  bool _confirmingDelete = false;
  bool _editingTitle = false;
  bool _savingTitle = false;
  bool _sharing = false;
  bool _downloading = false;
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resume;
    final ext = r.fileExtension.toUpperCase();
    final isPdf = ext == 'PDF';
    final dateStr = DateFormat('d MMM y').format(r.uploadedAt.toLocal());

    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s8, AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FileIcon(isPdf: isPdf, label: ext.isEmpty ? 'FILE' : ext),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_editingTitle)
                      _TitleEditRow(
                        controller: _titleController,
                        saving: _savingTitle,
                        onSave: _saveTitle,
                        onCancel: () =>
                            setState(() => _editingTitle = false),
                      )
                    else
                      Text(
                        r.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.subtitle,
                      ),
                    const SizedBox(height: 2),
                    Text('Uploaded $dateStr', style: AppText.caption),
                    if (r.isPrimary || r.atsScore != null) ...[
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        children: [
                          if (r.isPrimary) const _PrimaryChip(),
                          if (r.atsScore != null)
                            _AtsMatchBadge(score: r.atsScore!),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              _KebabMenu(
                isPrimary: r.isPrimary,
                sharing: _sharing,
                onSetPrimary: _setPrimary,
                onEditTitle: _startEditTitle,
                onDownload: _download,
                onShare: _share,
                onDelete: () => setState(() => _confirmingDelete = true),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          const Padding(
            padding: EdgeInsets.only(right: AppSpacing.s8),
            child: Divider(height: 1),
          ),
          const SizedBox(height: AppSpacing.s12),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s8),
            child: _AtsSection(
              resume: r,
              scanning: ref.watch(atsScanningProvider).contains(r.id),
              onScan: () => _scanAts(),
            ),
          ),
          if (_confirmingDelete) ...[
            const SizedBox(height: AppSpacing.s12),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: _DeleteConfirmCard(
                filename: r.displayName,
                onCancel: () => setState(() => _confirmingDelete = false),
                onConfirm: _delete,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Actions ──

  void _startEditTitle() {
    _titleController.text = widget.resume.displayName;
    setState(() {
      _editingTitle = true;
      _confirmingDelete = false;
    });
  }

  Future<void> _saveTitle() async {
    final newTitle = _titleController.text.trim();
    if (newTitle.isEmpty) return;
    if (newTitle == widget.resume.displayName) {
      setState(() => _editingTitle = false);
      return;
    }
    setState(() => _savingTitle = true);
    final err = await ref
        .read(resumeProvider.notifier)
        .updateTitle(widget.resume.id, newTitle);
    if (!mounted) return;
    setState(() {
      _savingTitle = false;
      if (err == null) _editingTitle = false;
    });
    if (err == null) {
      _showSuccess(context, 'Title updated');
    } else {
      _showError(context, err);
    }
  }

  Future<void> _scanAts({bool force = false}) async {
    final err = await ref
        .read(resumeProvider.notifier)
        .scanAts(widget.resume.id, force: force);
    if (!mounted) return;
    if (err != null) _showError(context, "Couldn't check this resume: $err");
  }

  Future<void> _setPrimary() async {
    final err = await ref.read(resumeProvider.notifier).setPrimary(widget.resume.id);
    if (!mounted) return;
    if (err == null) {
      _showSuccess(context, 'Primary resume updated');
    } else {
      _showError(context, err);
    }
  }

  Future<void> _delete() async {
    setState(() => _confirmingDelete = false);
    final err = await ref.read(resumeProvider.notifier).delete(widget.resume.slot);
    if (!mounted) return;
    if (err == null) {
      _showSuccess(context, 'Resume deleted');
    } else {
      _showError(context, err);
    }
  }

  /// Fetches the file through the API (like the web), then opens a PDF in
  /// the app's viewer (it has Share / save) or hands a Word file to the
  /// share sheet. Falls back to the raw link if the API can't serve it.
  Future<void> _download() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    _showLoading(context, 'Downloading…');
    final resume = widget.resume;
    final r = await ResumeRepository(dio: ref.read(dioProvider))
        .downloadResume(resume.slot);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _downloading = false);

    await r.fold(
      (_) async {
        final ok = await launchUrl(Uri.parse(resume.resumeFile),
            mode: LaunchMode.externalApplication);
        if (!ok && mounted) _showError(context, "Couldn't download this resume");
      },
      (bytes) async {
        final ext = resume.fileExtension.isEmpty ? 'pdf' : resume.fileExtension;
        final base = resume.displayName
            .replaceAll(RegExp(r'\.(pdf|docx?)$', caseSensitive: false), '')
            .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
            .trim();
        final filename = '${base.isEmpty ? 'resume' : base}.$ext';
        if (ext == 'pdf') {
          await PdfViewerScreen.show(context, bytes: bytes, title: filename);
          return;
        }
        try {
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(bytes, flush: true);
          await Share.shareXFiles([XFile(file.path)], text: 'My resume');
        } catch (_) {
          if (mounted) _showError(context, "Couldn't save this resume");
        }
      },
    );
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    _showLoading(context, 'Preparing to share…');
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get<List<int>>(
        widget.resume.resumeFile,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) throw 'Empty file';

      final dir = await getTemporaryDirectory();
      final filename = widget.resume.originalFilename ?? 'resume.pdf';
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      await Share.shareXFiles([XFile(file.path)], text: 'My resume');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _showError(context, 'Failed to share resume');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}

/// "Primary" — the selected resume (selected fill, never a coloured border).
class _PrimaryChip extends StatelessWidget {
  const _PrimaryChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: const BoxDecoration(
        color: AppColors.brand50,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 14, color: AppColors.brand950),
          const SizedBox(width: AppSpacing.s4),
          Text(
            'Primary',
            style: AppText.caption.copyWith(
              color: AppColors.brand950,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── File icon ─────────────────────────────────────────────────────────────────

/// File-type tile: `sunken` with the document icon and its extension.
class _FileIcon extends StatelessWidget {
  final bool isPdf;
  final String label;
  const _FileIcon({required this.isPdf, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 52,
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPdf ? Icons.picture_as_pdf_outlined : Icons.description_outlined,
            size: 22,
            color: AppColors.brand950,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                style: AppText.micro.copyWith(color: AppColors.body)),
          ),
        ],
      ),
    );
  }
}

// ── Kebab menu ────────────────────────────────────────────────────────────────

enum _MenuAction { setPrimary, editTitle, download, share, delete }

class _KebabMenu extends StatelessWidget {
  final bool isPrimary;
  final bool sharing;
  final VoidCallback onSetPrimary;
  final VoidCallback onEditTitle;
  final VoidCallback onDownload;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _KebabMenu({
    required this.isPrimary,
    required this.sharing,
    required this.onSetPrimary,
    required this.onEditTitle,
    required this.onDownload,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Options',
      offset: const Offset(0, 40),
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.more_vert_rounded, size: 22, color: AppColors.muted),
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        maximumSize: const Size(40, 40),
      ),
      onSelected: (a) {
        switch (a) {
          case _MenuAction.setPrimary:
            onSetPrimary();
            break;
          case _MenuAction.editTitle:
            onEditTitle();
            break;
          case _MenuAction.download:
            onDownload();
            break;
          case _MenuAction.share:
            onShare();
            break;
          case _MenuAction.delete:
            onDelete();
            break;
        }
      },
      itemBuilder: (_) => [
        if (!isPrimary)
          _menuRow(_MenuAction.setPrimary, Icons.star_border_rounded,
              'Set as primary')
        else
          _menuRow(null, Icons.star_rounded, 'Already primary',
              disabled: true),
        _menuRow(_MenuAction.editTitle, Icons.drive_file_rename_outline_rounded,
            'Edit title'),
        _menuRow(_MenuAction.download, Icons.download_rounded, 'Download'),
        _menuRow(_MenuAction.share, Icons.share_outlined,
            sharing ? 'Sharing…' : 'Share'),
        const PopupMenuDivider(height: AppSpacing.s8),
        _menuRow(_MenuAction.delete, Icons.delete_outline_rounded,
            'Delete resume',
            danger: true),
      ],
    );
  }

  PopupMenuItem<_MenuAction> _menuRow(
    _MenuAction? value,
    IconData icon,
    String label, {
    bool danger = false,
    bool disabled = false,
  }) {
    final color = disabled
        ? AppColors.subtle
        : (danger ? AppColors.errorText : AppColors.title);
    final iconColor = disabled
        ? AppColors.subtle
        : (danger ? AppColors.errorText : AppColors.muted);
    return PopupMenuItem<_MenuAction>(
      value: value,
      enabled: !disabled,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: AppSpacing.s12),
          Text(label, style: AppText.label.copyWith(color: color)),
        ],
      ),
    );
  }
}

// ── ATS match badge ───────────────────────────────────────────────────────────

class _AtsMatchBadge extends StatelessWidget {
  final int score;
  const _AtsMatchBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final g = atsGrade(score.toDouble());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: BoxDecoration(color: g.soft, borderRadius: AppRadius.smAll),
      child: Text(
        'ATS ${g.label.toLowerCase()}',
        style: AppText.caption.copyWith(
          color: g.color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── ATS section (scanning / unreadable / scored / not scored) ─────────────────

class _AtsSection extends ConsumerWidget {
  final ResumeModel resume;
  final bool scanning;
  final VoidCallback onScan;

  const _AtsSection({
    required this.resume,
    required this.scanning,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = resume;
    if (scanning) {
      return Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.brand600),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              'Checking your ATS score… reading it the way an ATS would.',
              style: AppText.caption,
            ),
          ),
        ],
      );
    }
    if (r.atsUnreadable) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: const BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: AppRadius.smAll,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded,
                size: 18, color: AppColors.warningText),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                r.atsStatus == 'unsupported'
                    ? 'File type not supported for ATS checks. Upload a PDF or DOCX.'
                    : "We couldn't read this file — if we can't, an employer's "
                        'ATS probably can\'t either. Try a text-based PDF.',
                style: AppText.caption.copyWith(color: AppColors.warningText),
              ),
            ),
          ],
        ),
      );
    }
    final score = r.atsScore;
    if (score == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onScan,
          icon: const Icon(Icons.radar_rounded, size: 18),
          label: const Text('Check ATS score'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            minimumSize: const Size(0, 40),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AtsBar(score: score),
        if (r.atsReport != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => AtsReportSheet.show(
                context,
                resume: r,
                onRecheck: () => ref
                    .read(resumeProvider.notifier)
                    .scanAts(r.id, force: true),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                minimumSize: const Size(0, 40),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View full report'),
                  SizedBox(width: AppSpacing.s4),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ── ATS bar ───────────────────────────────────────────────────────────────────

class _AtsBar extends StatefulWidget {
  final int score;
  const _AtsBar({required this.score});

  @override
  State<_AtsBar> createState() => _AtsBarState();
}

class _AtsBarState extends State<_AtsBar> {
  double _animatedWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _animatedWidth = widget.score / 100);
    });
  }

  @override
  Widget build(BuildContext context) {
    final grade = atsGrade(widget.score.toDouble());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('ATS match score', style: AppText.caption)),
            Text(
              '${widget.score}%',
              style: AppText.label.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Container(
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.sunken,
            borderRadius: AppRadius.fullAll,
          ),
          clipBehavior: Clip.hardEdge,
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.slow,
              curve: AppMotion.enter,
              widthFactor: _animatedWidth.clamp(0.0, 1.0),
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: grade.color,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(_atsDescription(widget.score), style: AppText.caption),
      ],
    );
  }
}

// ── Delete confirmation card (inline) ─────────────────────────────────────────

class _DeleteConfirmCard extends StatelessWidget {
  final String filename;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _DeleteConfirmCard({
    required this.filename,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.mdAll,
      ),
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Delete '),
                TextSpan(
                  text: filename,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const TextSpan(text: '? This cannot be undone.'),
              ],
            ),
            style: AppText.label.copyWith(color: AppColors.errorText),
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40)),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: FilledButton(
                  onPressed: onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.surface,
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Empty slot ────────────────────────────────────────────────────────────────

class _EmptySlot extends StatelessWidget {
  final int slot;
  final VoidCallback onUpload;

  const _EmptySlot({required this.slot, required this.onUpload});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onUpload,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s24),
          child: Column(
            children: [
              Text(
                'SLOT $slot',
                style: AppText.micro.copyWith(letterSpacing: 0.6),
              ),
              const SizedBox(height: AppSpacing.s8),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.sunken,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.upload_file_rounded,
                    size: 22, color: AppColors.brand950),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Upload resume',
                style: AppText.label.copyWith(
                  color: AppColors.brand700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text('PDF, DOC or DOCX · up to 5 MB', style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton shaped like a resume card (first load only).
class _ResumeCardSkeleton extends StatelessWidget {
  const _ResumeCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: _cardDecoration(),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 44, height: 52),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 170, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 110, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 6),
        ],
      ),
    );
  }
}

// ── Inline title edit row ─────────────────────────────────────────────────────

class _TitleEditRow extends StatelessWidget {
  final TextEditingController controller;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _TitleEditRow({
    required this.controller,
    required this.saving,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: BorderSide(color: AppColors.borderStrong),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSave(),
            style: AppText.label.copyWith(
              color: AppColors.title,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8, vertical: 10),
              border: border,
              enabledBorder: border,
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.smAll,
                borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s4),
        saving
            ? const SizedBox(
                width: 40,
                height: 40,
                child: Padding(
                  padding: EdgeInsets.all(11),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.brand600),
                ),
              )
            : _iconBtn(
                icon: Icons.check_rounded,
                tooltip: 'Save title',
                bg: AppColors.brand950,
                fg: AppColors.surface,
                onTap: onSave,
              ),
        _iconBtn(
          icon: Icons.close_rounded,
          tooltip: 'Cancel',
          bg: AppColors.sunken,
          fg: AppColors.body,
          onTap: onCancel,
        ),
      ],
    );
  }

  static Widget _iconBtn({
    required IconData icon,
    required String tooltip,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    // 32px visual square inside a 40px hit area.
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 20,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smAll),
              child: Icon(icon, size: 18, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

// ── ATS helpers ───────────────────────────────────────────────────────────────

String _atsDescription(int s) => switch (atsGrade(s.toDouble()).label) {
      'Excellent' => 'ATS will read this cleanly. Strong, measurable results.',
      'Good' => 'Reads well in most ATS. A few fixes can make it Excellent.',
      'Fair' => 'Readable, but gaps will cost you rankings.',
      _ => 'Important info is hard for an ATS to find — see the fixes.',
    };

// ── SnackBar helpers ──────────────────────────────────────────────────────────

// Thin wrappers over the app-wide helper (utils/snack_utils.dart).
void _showSuccess(BuildContext context, String msg) =>
    context.showSuccessSnackBar(msg);

void _showError(BuildContext context, String msg) =>
    context.showErrorSnackBar(msg);

void _showLoading(BuildContext context, String msg) =>
    context.showLoadingSnackBar(msg);
