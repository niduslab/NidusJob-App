import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';

void main() {
  group('QuillHtml', () {
    test('round-trips bold/italic formatting through HTML', () {
      final doc = QuillHtml.documentFromSaved(
        '<p><strong>Bold</strong> and <em>italic</em> text.</p>',
      );
      expect(doc.toPlainText().trim(), 'Bold and italic text.');

      final html = QuillHtml.htmlFromDocument(doc);
      expect(html, contains('<strong>Bold</strong>'));
      expect(html, contains('<em>italic</em>'));

      // Re-parsing the HTML we just produced should give the same text back.
      final reparsed = QuillHtml.documentFromSaved(html);
      expect(reparsed.toPlainText().trim(), 'Bold and italic text.');
    });

    test('renders lists correctly', () {
      final doc = QuillHtml.documentFromSaved(
        '<ul><li>First</li><li>Second</li></ul>',
      );
      final text = doc.toPlainText();
      expect(text, contains('First'));
      expect(text, contains('Second'));

      final html = QuillHtml.htmlFromDocument(doc);
      expect(html, contains('<li>First</li>'));
      expect(html, contains('<li>Second</li>'));
    });

    test('legacy plain-text values (saved before this fix) are not mistaken for HTML', () {
      final doc = QuillHtml.documentFromSaved(
        'Just plain text, no markup at all.',
      );
      expect(doc.toPlainText().trim(), 'Just plain text, no markup at all.');
    });

    test('null/empty input yields an empty document without throwing', () {
      expect(QuillHtml.documentFromSaved(null).toPlainText().trim(), '');
      expect(QuillHtml.documentFromSaved('').toPlainText().trim(), '');
    });

    test('malformed HTML falls back to plain text instead of throwing', () {
      const malformed = '<p>unterminated tag <strong>oops';
      final doc = QuillHtml.documentFromSaved(malformed);
      expect(doc.toPlainText(), isNotEmpty);
    });
  });
}
