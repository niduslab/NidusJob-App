import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/resume/view/ats_report_sheet.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class _C {
  static const brand = Color(0xFF2CB977);
  static const brandLight = Color(0xFF1E5C44);
  static const brandDark = Color(0xFF184840);
  static const bg = Color(0xFFE8F7EE);
  static const cardBorder = Color(0xFFD1E8DC);
  static const textDark = Color(0xFF1A2B4A);
  static const textMuted = Color(0xFF6B7280);
  static const successLight = Color(0xFFDCFCE7);
  static const successText = Color(0xFF15803D);
  static const error = Color(0xFFEF4444);
  static const errorDark = Color(0xFFDC2626);
  static const errorSurface = Color(0xFFFEF2F2);
  static const errorBorder = Color(0xFFFECACA);
  static const warningText = Color(0xFF854D0E);
  static const grey200 = Color(0xFFEEEEEE);
  static const grey300 = Color(0xFFE0E0E0);
  static const grey400 = Color(0xFFBDBDBD);
  static const grey500 = Color(0xFF9E9E9E);
  static const surface = Color(0xFFF4F6F9);
}

class ResumeView extends ConsumerWidget {
  const ResumeView({super.key});

  static const routePath = '/resumes';
  static const _maxSlots = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(resumeProvider);
    final resumes = state.asData?.value ?? [];
    final isLoading = state.isLoading;

    return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppHeader(
        title: 'My Resumes',
        showBell: false,
        actions: [
          if (isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: _C.brand, strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: _C.brand,
        onRefresh: () => ref.refresh(resumeProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const _AtsInfoBanner(),
            const SizedBox(height: 14),
            _SectionHeader(used: resumes.length, total: _maxSlots),
            const SizedBox(height: 14),
            ...List.generate(_maxSlots, (i) {
              final slot = i + 1;
              final resume = resumes
                  .cast<ResumeModel?>()
                  .firstWhere((r) => r?.slot == slot, orElse: () => null);
              if (resume != null) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ResumeCard(resume: resume),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EmptySlot(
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

// ── ATS info banner ────────────────────────────────────────────────────────────

class _AtsInfoBanner extends StatelessWidget {
  const _AtsInfoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
      decoration: BoxDecoration(
        color: _C.bg,
        border: Border.all(color: _C.cardBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline_rounded, size: 16, color: _C.brand),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: _C.brandLight,
                ),
                children: [
                  TextSpan(
                    text: 'ATS score',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        ' reflects how well your resume matches job listings. '
                        'Keep your primary CV above 75% for best results.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section header ─────────────────────────────────────────────────────────────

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
            const Text(
              'Saved resumes',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _C.textDark,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: _C.bg,
                border: Border.all(color: _C.cardBorder),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.layers_outlined,
                      size: 12, color: _C.brandLight),
                  const SizedBox(width: 4),
                  Text(
                    '$used/$total used',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _C.brandLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        const Text(
          'One resume can be set as primary for quick applications.',
          style: TextStyle(fontSize: 12, height: 1.4, color: _C.textMuted),
        ),
      ],
    );
  }
}

// ── Resume card ────────────────────────────────────────────────────────────────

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
    final dateStr = DateFormat('MMM d, yyyy').format(r.uploadedAt.toLocal());

    return Container(
      decoration: BoxDecoration(
        color: r.isPrimary ? const Color(0xFFFDFFFE) : Colors.white,
        border: Border.all(
          color: r.isPrimary ? _C.brand : _C.cardBorder,
          width: r.isPrimary ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FileIcon(isPdf: isPdf, label: ext.isEmpty ? 'FILE' : ext),
              const SizedBox(width: 10),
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
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _C.textDark,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 11, color: _C.textMuted),
                        const SizedBox(width: 3),
                        Text(
                          dateStr,
                          style: const TextStyle(
                              fontSize: 11, color: _C.textMuted),
                        ),
                      ],
                    ),
                    if (r.isPrimary) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _C.successLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.star_rounded,
                                size: 11, color: _C.successText),
                            SizedBox(width: 3),
                            Text(
                              'Primary',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _C.successText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _KebabMenu(
                    isPrimary: r.isPrimary,
                    sharing: _sharing,
                    onSetPrimary: _setPrimary,
                    onEditTitle: _startEditTitle,
                    onDownload: _download,
                    onShare: _share,
                    onDelete: () => setState(() => _confirmingDelete = true),
                  ),
                  const SizedBox(height: 5),
                  if (r.atsScore != null) _AtsMatchBadge(score: r.atsScore!),
                ],
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(height: 1, color: _C.grey200),
          const SizedBox(height: 9),
          _AtsSection(
            resume: r,
            scanning: ref.watch(atsScanningProvider).contains(r.id),
            onScan: () => _scanAts(),
          ),
          if (_confirmingDelete) ...[
            const SizedBox(height: 10),
            _DeleteConfirmCard(
              filename: r.displayName,
              onCancel: () => setState(() => _confirmingDelete = false),
              onConfirm: _delete,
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

  Future<void> _download() async {
    final uri = Uri.parse(widget.resume.resumeFile);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!ok) _showError(context, 'Could not open download link');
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

// ── File icon ──────────────────────────────────────────────────────────────────

class _FileIcon extends StatelessWidget {
  final bool isPdf;
  final String label;
  const _FileIcon({required this.isPdf, required this.label});

  @override
  Widget build(BuildContext context) {
    final bg = isPdf ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF);
    final border = isPdf ? const Color(0xFFFECACA) : const Color(0xFFBFDBFE);
    final fg = isPdf ? const Color(0xFFDC2626) : const Color(0xFF2563EB);
    return Container(
      width: 40,
      height: 46,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPdf ? Icons.picture_as_pdf_rounded : Icons.description_rounded,
            size: 20,
            color: fg,
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Kebab menu ─────────────────────────────────────────────────────────────────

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
      offset: const Offset(0, 36),
      padding: EdgeInsets.zero,
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: _C.cardBorder),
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
        const PopupMenuDivider(height: 6),
        _menuRow(_MenuAction.delete, Icons.delete_outline_rounded,
            'Delete resume',
            danger: true),
      ],
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border.all(color: _C.grey300),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: const Icon(Icons.more_vert_rounded,
            size: 16, color: Color(0xFF757575)),
      ),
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
        ? _C.grey400
        : (danger ? _C.errorDark : _C.textDark);
    final iconColor = disabled
        ? _C.grey300
        : (danger ? _C.error : _C.textMuted);
    return PopupMenuItem<_MenuAction>(
      value: value,
      enabled: !disabled,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 9),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── ATS match badge ────────────────────────────────────────────────────────────

class _AtsMatchBadge extends StatelessWidget {
  final int score;
  const _AtsMatchBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _atsBadgeStyle(score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

// ── ATS section (scanning / unreadable / scored / not scored) ──────────────────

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
      return const Row(
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: _C.brand),
          ),
          SizedBox(width: 10),
          Text(
            'Checking ATS score… reading it like an ATS would',
            style: TextStyle(fontSize: 11.5, color: _C.textMuted),
          ),
        ],
      );
    }
    if (r.atsUnreadable) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              size: 16, color: _C.warningText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              r.atsStatus == 'unsupported'
                  ? 'File type not supported for ATS checks. Upload a PDF or DOCX.'
                  : "We couldn't read this file — if we can't, an employer's "
                      'ATS probably can\'t either. Try a text-based PDF.',
              style: const TextStyle(fontSize: 11.5, color: _C.warningText),
            ),
          ),
        ],
      );
    }
    final score = r.atsScore;
    if (score == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onScan,
          icon: const Icon(Icons.radar_rounded, size: 16),
          label: const Text('Check ATS score'),
          style: TextButton.styleFrom(
            foregroundColor: _C.brand,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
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
                foregroundColor: _C.brand,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('View full report →',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }
}

// ── ATS bar ────────────────────────────────────────────────────────────────────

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
    final fill = _atsFillGradient(widget.score);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'ATS match score',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _C.textMuted,
                ),
              ),
            ),
            Text(
              '${widget.score}%',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _C.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: _C.grey200,
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            children: [
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                widthFactor: _animatedWidth.clamp(0.0, 1.0),
                heightFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: fill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _atsDescription(widget.score),
          style: const TextStyle(fontSize: 10, color: _C.textMuted),
        ),
      ],
    );
  }
}

// ── Delete confirmation card (inline) ──────────────────────────────────────────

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
      decoration: BoxDecoration(
        color: _C.errorSurface,
        border: Border.all(color: _C.errorBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: _C.errorDark,
              ),
              children: [
                const TextSpan(text: 'Remove '),
                TextSpan(
                  text: filename,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const TextSpan(text: '? This cannot be undone.'),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _C.textDark,
                    side: const BorderSide(color: _C.grey300),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.error,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Empty slot ─────────────────────────────────────────────────────────────────

class _EmptySlot extends StatelessWidget {
  final int slot;
  final VoidCallback onUpload;

  const _EmptySlot({required this.slot, required this.onUpload});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onUpload,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _C.cardBorder,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'SLOT $slot',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
                color: _C.grey500,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _C.bg,
                shape: BoxShape.circle,
                border: Border.all(color: _C.cardBorder, width: 1.5),
              ),
              child: const Icon(Icons.add_rounded,
                  size: 18, color: _C.brand),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add resume',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _C.brand,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'PDF, DOC, DOCX · Max 5 MB',
              style: TextStyle(fontSize: 11, color: _C.textMuted),
            ),
          ],
        ),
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
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 30,
            child: TextField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSave(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _C.textDark,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: _C.grey300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: _C.grey300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: _C.brand, width: 1.5),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 5),
        saving
            ? const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _C.brand),
              )
            : _iconBtn(
                icon: Icons.check_rounded,
                bg: _C.brand,
                fg: Colors.white,
                onTap: onSave,
              ),
        const SizedBox(width: 4),
        _iconBtn(
          icon: Icons.close_rounded,
          bg: _C.grey200,
          fg: _C.textMuted,
          onTap: onCancel,
        ),
      ],
    );
  }

  static Widget _iconBtn({
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 14, color: fg),
      ),
    );
  }
}

// ── ATS helpers ────────────────────────────────────────────────────────────────

// Same grade bands as the backend scorer and the web (see atsGrade).
(Color, Color, String) _atsBadgeStyle(int s) {
  final g = atsGrade(s.toDouble());
  return (g.soft, g.color, g.label);
}

LinearGradient _atsFillGradient(int s) {
  final c = atsGrade(s.toDouble()).color;
  return LinearGradient(colors: [c, c.withValues(alpha: 0.75)]);
}

String _atsDescription(int s) => switch (atsGrade(s.toDouble()).label) {
      'Excellent' => 'ATS will read this cleanly. Strong, measurable results.',
      'Good' => 'Reads well in most ATS. A few fixes can make it Excellent.',
      'Fair' => 'Readable, but gaps will cost you rankings.',
      _ => 'Important info is hard for an ATS to find — see the fixes.',
    };

// ── SnackBar helpers ───────────────────────────────────────────────────────────

void _showSuccess(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF25D97C)),
          const SizedBox(width: 8),
          Expanded(child: Text(msg)),
        ],
      ),
      backgroundColor: _C.brandDark,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      duration: const Duration(seconds: 3),
    ),
  );
}

void _showError(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg),
      backgroundColor: _C.errorDark,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}

void _showLoading(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
                color: Colors.white, strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(msg)),
        ],
      ),
      backgroundColor: _C.brandDark,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      duration: const Duration(seconds: 60),
    ),
  );
}
