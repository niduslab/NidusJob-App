import 'package:flutter_quill/flutter_quill.dart' show Document;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

/// Bridges the Quill editor's Delta model to the HTML string the backend
/// (and the web client, via Tiptap) actually stores for description-type
/// profile fields. Web already writes real HTML into these plain-text
/// columns — this makes Flutter round-trip the same wire format instead of
/// discarding formatting via `toPlainText()`.
class QuillHtml {
  const QuillHtml._();

  /// Builds an editable [Document] from a saved backend value. Values saved
  /// before this fix (or written by a client with no formatting) are plain
  /// text, not HTML — those are detected and inserted as-is rather than
  /// parsed, since parsing plain text as HTML would mangle it.
  static Document documentFromSaved(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return Document();
    if (!_looksLikeHtml(text)) {
      return Document()..insert(0, text);
    }
    try {
      final delta = HtmlToDelta().convert(text);
      return Document.fromDelta(delta);
    } catch (_) {
      // Malformed HTML shouldn't crash the editor — fall back to showing
      // the raw saved value as plain text.
      return Document()..insert(0, text);
    }
  }

  /// Serializes the editor's current content to HTML for saving.
  static String htmlFromDocument(Document document) {
    final ops = document.toDelta().toJson();
    return QuillDeltaToHtmlConverter(ops).convert();
  }

  static bool _looksLikeHtml(String text) =>
      RegExp(r'<[a-zA-Z][^>]*>').hasMatch(text);
}
