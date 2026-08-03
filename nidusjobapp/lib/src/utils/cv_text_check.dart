import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Checks whether a picked CV file (pdf/docx) has an extractable text layer,
/// mirroring the backend's own extraction step (PyPDF2/python-docx) so a
/// scanned/image-only or empty-template file is rejected client-side instead
/// of round-tripping to the server first.
class CvTextCheck {
  const CvTextCheck._();

  static const _minChars = 100;

  /// True if the file has enough extractable text. Legacy `.doc` (and any
  /// other unsupported extension) has no lightweight client-side parser
  /// available, so it's let through — the backend has the final say there.
  static Future<bool> hasReadableText(String filePath, String extension) async {
    final ext = extension.toLowerCase();
    try {
      final bytes = await File(filePath).readAsBytes();
      if (ext == 'pdf') {
        final document = PdfDocument(inputBytes: bytes);
        final text = PdfTextExtractor(document).extractText();
        document.dispose();
        return text.trim().length >= _minChars;
      }
      if (ext == 'docx') {
        final archive = ZipDecoder().decodeBytes(bytes);
        final doc = archive.findFile('word/document.xml');
        if (doc == null) return false;
        final xml = utf8.decode(doc.content, allowMalformed: true);
        final text = xml.replaceAll(RegExp(r'<[^>]+>'), ' ');
        return text.trim().length >= _minChars;
      }
      return true;
    } catch (_) {
      // A parsing failure here isn't proof the file is bad — don't block
      // the upload on our own parser's shortcomings.
      return true;
    }
  }
}
