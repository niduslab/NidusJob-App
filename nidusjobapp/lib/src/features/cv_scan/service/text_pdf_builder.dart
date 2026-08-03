import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

/// Wraps raw OCR text in a real text-layer PDF.
///
/// The backend CV parser only extracts text from a PDF's text layer (PyPDF2) —
/// it cannot OCR images. A photographed CV has no text layer, so we OCR on
/// device, then rebuild the text into a plain PDF the backend can read.
class TextPdfBuilder {
  const TextPdfBuilder._();

  static Future<Uint8List> build(String text) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(text, style: const pw.TextStyle(fontSize: 11)),
        ],
      ),
    );
    return doc.save();
  }
}
