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
    // Covers empty HTML such as "<p></p>" (what the web editor saves for a
    // blank field): it converts to an empty Delta, which Document.fromDelta
    // rejects, and the fallback below would then show the raw tags.
    if (isBlank(text)) return Document();
    if (!_looksLikeHtml(text)) {
      return Document()..insert(0, text);
    }
    try {
      final delta = HtmlToDelta().convert(text);
      if (delta.isEmpty) return Document();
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

  /// True when [value] has no visible text: null, empty, whitespace, or
  /// HTML with only tags/&nbsp; (e.g. "<p></p>", "<p><br></p>").
  static bool isBlank(String? value) {
    if (value == null) return true;
    final visible = value
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
    return visible.isEmpty;
  }

  static bool _looksLikeHtml(String text) =>
      RegExp(r'<[a-zA-Z][^>]*>').hasMatch(text);
}
