import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PdfViewerScreen extends StatefulWidget {
  final Uint8List bytes;
  final String title;

  const PdfViewerScreen({super.key, required this.bytes, required this.title});

  static Future<void> show(
    BuildContext context, {
    required Uint8List bytes,
    required String title,
  }) {
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfViewerScreen(bytes: bytes, title: title),
      ),
    );
  }

  static Widget inline({required Uint8List bytes}) =>
      _InlinePdfView(bytes: bytes);

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? _filePath;
  int _totalPages = 0;
  int _currentPage = 0;
  bool _isReady = false;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _writeToTemp();
  }

  Future<void> _writeToTemp() async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${widget.title}');
    await file.writeAsBytes(widget.bytes, flush: true);
    if (mounted) setState(() => _filePath = file.path);
  }

  Future<void> _share() async {
    if (_filePath == null || _isSharing) return;
    setState(() => _isSharing = true);
    try {
      await Share.shareXFiles(
        [XFile(_filePath!)],
        text: widget.title,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pages sit on a neutral backdrop so their white edges stay visible.
      backgroundColor: AppColors.sunken,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.title),
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: AppText.label.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (_isReady && _totalPages > 0)
              Text(
                'Page ${_currentPage + 1} of $_totalPages',
                style: AppText.caption,
              ),
          ],
        ),
        actions: [
          if (_filePath != null)
            IconButton(
              icon: _isSharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.brand600),
                    )
                  : const Icon(Icons.ios_share_rounded,
                      size: 20, color: AppColors.title),
              onPressed: _share,
              tooltip: 'Share or download',
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: _filePath == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand600),
            )
          : PDFView(
              filePath: _filePath!,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: true,
              pageFling: true,
              fitEachPage: true,
              onRender: (pages) {
                if (mounted) {
                  setState(() {
                    _totalPages = pages ?? 0;
                    _isReady = true;
                  });
                }
              },
              onPageChanged: (page, _) {
                if (mounted) setState(() => _currentPage = page ?? 0);
              },
            ),
    );
  }
}

// ── Inline PDF Widget (for embedding in tabs / sheets) ────────────────────────

class _InlinePdfView extends StatefulWidget {
  final Uint8List bytes;
  const _InlinePdfView({required this.bytes});

  @override
  State<_InlinePdfView> createState() => _InlinePdfViewState();
}

class _InlinePdfViewState extends State<_InlinePdfView> {
  String? _filePath;

  @override
  void initState() {
    super.initState();
    _writeToTemp();
  }

  Future<void> _writeToTemp() async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/inline_preview.pdf');
    await file.writeAsBytes(widget.bytes, flush: true);
    if (mounted) setState(() => _filePath = file.path);
  }

  @override
  Widget build(BuildContext context) {
    if (_filePath == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.brand600),
      );
    }
    return PDFView(
      filePath: _filePath!,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
      fitEachPage: true,
    );
  }
}
