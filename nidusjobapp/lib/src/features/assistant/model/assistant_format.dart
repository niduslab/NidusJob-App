// Pure helpers for Nijo replies (no Flutter): the text parser, labels and
// where a card link goes. Same rules as the web's `assistantTextParse.ts` and
// `assistantFormat.ts`.

import 'assistant_models.dart';

// ── Reply text → blocks ────────────────────────────────────────────────────
// Paragraphs with line breaks, "- " / "• " / "* " bullets, "#" headings,
// **bold**, *italic* / _italic_ and pipe tables. Nothing becomes HTML.

class TextSegment {
  final String text;
  final bool bold;
  final bool italic;

  /// `inline code`: a URL, a handle, a file name.
  final bool code;

  /// A line break inside a line (the model wrote `<br>`, e.g. in a table cell).
  final bool br;

  const TextSegment(this.text,
      {this.bold = false, this.italic = false, this.code = false, this.br = false});

  @override
  bool operator ==(Object other) =>
      other is TextSegment &&
      other.text == text &&
      other.bold == bold &&
      other.italic == italic &&
      other.code == code &&
      other.br == br;

  @override
  int get hashCode => Object.hash(text, bold, italic, code, br);

  @override
  String toString() => br
      ? '\n'
      : code
          ? '`$text`'
          : bold
              ? '**$text**'
              : italic
                  ? '_${text}_'
                  : text;
}

typedef TextLine = List<TextSegment>;

sealed class TextBlock {
  const TextBlock();
}

class ParagraphBlock extends TextBlock {
  final List<TextLine> lines;
  const ParagraphBlock(this.lines);
}

class ListBlock extends TextBlock {
  final List<TextLine> items;
  const ListBlock(this.items);
}

class HeadingBlock extends TextBlock {
  final TextLine text;
  const HeadingBlock(this.text);
}

class TableBlock extends TextBlock {
  final List<TextLine>? header;
  final List<List<TextLine>> rows;
  const TableBlock(this.header, this.rows);
}

final _bullet = RegExp(r'^\s*[-•*]\s+(.*)$');
final _heading = RegExp(r'^\s*#{1,6}\s+(.*)$');
final _tableRule = RegExp(r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$');
// **bold** / __bold__, then *italic* / _italic_. A single marker only counts
// when it hugs the words ("*Suggested:*", not "2 * 3") and isn't inside a
// word ("a*b*c", "under_review").
final _inline = RegExp(
  r'(`[^`\n]+`|\*\*[^*\n]+\*\*|__[^_\n]+__|(?<![\w*])\*(?![\s*])[^*\n]*?[^\s*]\*(?![\w*])|(?<![\w_])_(?![\s_])[^_\n]*?[^\s_]_(?![\w_]))',
);

// The model sometimes writes a little HTML. It never becomes HTML here: <br>
// is a line break, <b>/<strong> and <i>/<em> become **bold** / *italic*,
// other common tags are dropped (web: assistantTextParse.ts, 2026-11-14).
final _br = RegExp(r'<br\s*/?>', caseSensitive: false);

String _fromHtml(String text) => text
    .replaceAll(RegExp(r'</?(?:b|strong)>', caseSensitive: false), '**')
    .replaceAll(RegExp(r'</?(?:i|em)>', caseSensitive: false), '*')
    .replaceAll(
        RegExp(r'</?(?:p|span|u|div|ul|ol|li|small|code)(?:\s[^>]*)?>',
            caseSensitive: false),
        ' ')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&');

TextLine parseInline(String text) {
  final pieces = text.split(_br);
  if (pieces.length > 1) {
    return [
      for (final (i, piece) in pieces.indexed) ...[
        if (i > 0) const TextSegment('\n', br: true),
        ..._parsePlainInline(_fromHtml(piece).trim()),
      ],
    ];
  }
  return _parsePlainInline(_fromHtml(text));
}

TextLine _parsePlainInline(String text) {
  final out = <TextSegment>[];
  var last = 0;
  for (final m in _inline.allMatches(text)) {
    if (m.start > last) out.add(TextSegment(text.substring(last, m.start)));
    final part = m.group(0)!;
    last = m.end;
    if (part.startsWith('`')) {
      final inner = part.substring(1, part.length - 1);
      if (inner.isNotEmpty) out.add(TextSegment(inner, code: true));
      continue;
    }
    final double = part.startsWith('**') || part.startsWith('__');
    final inner = double
        ? part.substring(2, part.length - 2)
        : part.substring(1, part.length - 1);
    if (inner.isNotEmpty) {
      out.add(TextSegment(inner, bold: double, italic: !double));
    }
  }
  if (last < text.length) out.add(TextSegment(text.substring(last)));
  return out;
}

/// "| a | b \| c |" → ["a", "b | c"].
List<String> _splitRow(String line) {
  var text = line.trim();
  if (text.startsWith('|')) text = text.substring(1);
  if (text.endsWith('|') && !text.endsWith(r'\|')) {
    text = text.substring(0, text.length - 1);
  }
  final cells = <String>[];
  final cell = StringBuffer();
  for (var k = 0; k < text.length; k++) {
    if (text[k] == r'\' && k + 1 < text.length && text[k + 1] == '|') {
      cell.write('|');
      k++;
    } else if (text[k] == '|') {
      cells.add(cell.toString().trim());
      cell.clear();
    } else {
      cell.write(text[k]);
    }
  }
  cells.add(cell.toString().trim());
  return cells;
}

bool _isPipeRow(String line) {
  final t = line.trim();
  return t.length > 2 && t.startsWith('|') && t.endsWith('|');
}

bool _tableStarts(String line, String? next) =>
    !_tableRule.hasMatch(line) &&
    (_isPipeRow(line) ||
        (line.contains('|') && next != null && _tableRule.hasMatch(next)));

List<TextBlock> parseAssistantText(String content) {
  final blocks = <TextBlock>[];
  final lines = content.replaceAll(RegExp(r'\r\n?'), '\n').split('\n');
  var gap = true; // a blank line (or the start) ends the paragraph/list
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final last = blocks.isEmpty ? null : blocks.last;
    if (line.trim().isEmpty) {
      gap = true;
      continue;
    }
    final next = i + 1 < lines.length ? lines[i + 1] : null;
    if (_tableStarts(line, next)) {
      final rows = <List<String>>[];
      List<String>? header;
      if (next != null && _tableRule.hasMatch(next)) {
        header = _splitRow(line);
        i++;
      } else {
        rows.add(_splitRow(line));
      }
      while (i + 1 < lines.length &&
          lines[i + 1].trim().isNotEmpty &&
          (lines[i + 1].contains('|') || _tableRule.hasMatch(lines[i + 1]))) {
        i++;
        if (!_tableRule.hasMatch(lines[i])) rows.add(_splitRow(lines[i]));
      }
      var width = header?.length ?? 0;
      for (final r in rows) {
        if (r.length > width) width = r.length;
      }
      List<TextLine> pad(List<String> cells) => [
            for (var k = 0; k < width; k++)
              parseInline(k < cells.length ? cells[k] : ''),
          ];
      blocks.add(TableBlock(header == null ? null : pad(header), [
        for (final r in rows) pad(r),
      ]));
      gap = true;
      continue;
    }
    final bullet = _bullet.firstMatch(line);
    final heading = _heading.firstMatch(line);
    if (bullet != null) {
      final item = parseInline(bullet.group(1)!);
      if (!gap && last is ListBlock) {
        last.items.add(item);
      } else {
        blocks.add(ListBlock([item]));
      }
    } else if (heading != null) {
      blocks.add(HeadingBlock(parseInline(heading.group(1)!)));
    } else if (!gap && last is ParagraphBlock) {
      last.lines.add(parseInline(line));
    } else {
      blocks.add(ParagraphBlock([parseInline(line)]));
    }
    gap = heading != null;
  }
  return blocks;
}

/// The reply as plain text (for "Copy").
String plainText(String content) => _fromHtml(content.replaceAll(_br, '\n'))
    .replaceAllMapped(_inline, (m) {
      final p = m.group(0)!;
      return p.startsWith('**') || p.startsWith('__')
          ? p.substring(2, p.length - 2)
          : p.substring(1, p.length - 1);
    })
    .replaceAll(RegExp(r'^\s*#{1,6}\s+', multiLine: true), '')
    .trim();

// ── Labels ─────────────────────────────────────────────────────────────────

const _skipReasons = {
  'external': 'Apply on the company site',
  'screening': 'Has screening questions — answer them or apply yourself',
  'closed': 'No longer open',
  'already_applied': 'Already applied',
  'daily_limit': 'Daily limit reached',
  'quota': "Your plan's application limit is reached",
  'profile': 'Complete your profile first',
  'no_cv': 'Upload a CV first',
  'cover_letter': "Not sent — the cover letter couldn't be written",
  'error': "Couldn't apply",
};

String skipReasonLabel(ApplySkippedItem item) {
  if (item.reason.isEmpty && item.error.isNotEmpty) return item.error;
  return _skipReasons[item.reason] ?? _skipReasons['error']!;
}

/// What stopped a bulk apply early (null = it ran to the end).
String? stopReasonLabel(String stopped) => switch (stopped) {
      'quota' => "Stopped: your plan's application limit is reached.",
      'profile' => "Stopped: your profile isn't complete enough to apply.",
      'no_cv' => 'Stopped: applications need a CV.',
      'cover_letter' =>
        "Stopped: the cover letter couldn't be written, so nothing more was sent.",
      'daily_limit' =>
        "Stopped at today's limit — the rest can be applied to tomorrow.",
      _ => null,
    };

/// "CV “Main CV” · AI cover letter" — what went out with an application.
String sentWith(String? cv, String? coverLetter) {
  final parts = <String>[];
  if (cv != null) parts.add('CV “$cv”');
  if (coverLetter == 'ai') {
    parts.add('AI cover letter');
  } else if (coverLetter == 'own') {
    parts.add('your cover letter');
  } else if (cv != null) {
    parts.add('no cover letter');
  }
  return parts.join(' · ');
}

/// "under_review" → "Under review".
String applicationStatusLabel(String status) {
  final words = status.toLowerCase().split('_').where((w) => w.isNotEmpty);
  if (words.isEmpty) return 'Applied';
  final s = words.join(' ');
  return '${s[0].toUpperCase()}${s.substring(1)}';
}

/// Suggested next questions after the latest answer, from its cards.
List<String> followUpsFor(List<AssistantCard> cards) {
  final out = <String>[];
  if (cards.any((c) => c is AssistantJobsCard)) {
    out.addAll(['Apply to all of these', 'Only remote ones',
        'Tell me more about the first one']);
  }
  if (cards.any((c) => c is AssistantApplyResultCard)) {
    out.addAll(['Keep applying to new matching jobs', 'Show my applications']);
  }
  if (cards.any((c) => c is AssistantApplicationsCard)) {
    out.addAll(['Any interview invitations?', 'Which ones went quiet?']);
  }
  if (cards.any((c) => c is AssistantProfileCompletionCard)) {
    out.add('Help me improve my headline');
  }
  if (out.isEmpty) out.add('Find jobs that match me');
  return out.toSet().take(5).toList();
}

/// The backend appends "Done: `summary`." / "Cancelled: …" /
/// "Couldn't do it: …" after a confirm card is decided; reading that back
/// keeps the card settled after a reload.
AssistantActionStatus? decisionFromThread(
    List<AssistantMessage> messages, String summary) {
  final replies = {
    for (final m in messages)
      if (!m.isUser) m.content.trim(),
  };
  if (replies.contains('Done: $summary.')) return 'done';
  if (replies.contains('Cancelled: $summary.')) return 'cancelled';
  if (replies.contains("Couldn't do it: $summary.")) return 'failed';
  return null;
}

/// What Nijo is probably doing while a reply is on its way, guessed from the
/// message (shown one step at a time).
List<String> thinkingStepsFor(String text) {
  final t = text.toLowerCase();
  if (RegExp(r'\bappl(y|ying)\b|auto-?apply|autopilot').hasMatch(t)) {
    return const ['Understanding your request', 'Finding jobs that match you',
      'Checking each job', 'Applying'];
  }
  if (RegExp(r'application|interview|invitation|shortlist|offer|withdraw|status')
      .hasMatch(t)) {
    return const ['Checking your applications', 'Reading statuses'];
  }
  if (RegExp(r'profile|headline|summary|skill|missing|\bcv\b|resume|complete')
      .hasMatch(t)) {
    return const ['Reading your profile', "Checking what's missing"];
  }
  if (RegExp(r'job|role|position|remote|find|search|recommend|match|hiring|vacanc')
      .hasMatch(t)) {
    return const ['Understanding your request', 'Searching jobs',
      'Ranking by your profile'];
  }
  return const ['Understanding your request', 'Working on it',
    'Writing the answer'];
}

/// "Good morning" / "Good afternoon" / "Good evening".
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h < 5) return 'Good evening';
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

/// "2026-11-03" → "3 Nov".
String formatDay(String? ymd) {
  final d = DateTime.tryParse(ymd ?? '');
  if (d == null) return '';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep',
    'Oct', 'Nov', 'Dec'];
  final now = DateTime.now();
  return d.year == now.year
      ? '${d.day} ${m[d.month - 1]}'
      : '${d.day} ${m[d.month - 1]} ${d.year}';
}

// ── Where a card link goes ─────────────────────────────────────────────────

sealed class AssistantLinkTarget {
  const AssistantLinkTarget();
}

/// A job: load it (by slug or id) and open Job detail.
class JobLinkTarget extends AssistantLinkTarget {
  final String slugOrId;
  const JobLinkTarget(this.slugOrId);
}

/// An app screen.
class RouteLinkTarget extends AssistantLinkTarget {
  final String path;
  const RouteLinkTarget(this.path);
}

/// Opens in the browser (company sites, mail, web-only pages).
class ExternalLinkTarget extends AssistantLinkTarget {
  final Uri uri;
  const ExternalLinkTarget(this.uri);
}

const webBase = 'https://nidusjob.com';

/// Web paths the app has a screen for. Route strings are kept literal so
/// this file stays free of Flutter imports; `assistant_links_test` checks
/// them against the router.
const webToAppRoutes = {
  '/jobseeker/applied-jobs': '/jobs/applied',
  '/jobseeker/my-profile': '/profile',
  '/jobseeker/resume': '/resumes',
  '/jobseeker/verification': '/verification',
  '/jobseeker/refer-earn': '/refer-earn',
  '/jobseeker/interview-invitations': '/interviews',
  '/jobseeker/saved-jobs': '/jobs/saved',
  '/jobseeker/recommended-jobs': '/jobs/recommended',
  '/jobseeker/external-jobs': '/jobs/external',
  '/jobseeker/saved-companies': '/companies/saved',
  '/jobseeker/following-companies': '/companies/following',
  '/jobseeker/notifications': '/notifications',
  '/jobseeker/support': '/support',
  '/jobseeker/dashboard': '/',
  '/jobseeker/assistant': '/assistant',
  '/jobseeker/assistant/activity': '/assistant/activity',
  '/jobseeker/assistant/mock-interview': '/assistant/mock-interview',
  '/pricing/job-seeker': '/settings/plans',
  '/pricing': '/settings/plans',
  '/jobs': '/jobs/all',
  '/companies': '/companies',
};

/// App path for a Nijo notification link (`/jobseeker/assistant?c=12`,
/// `/jobseeker/assistant/activity`); anything else opens Nijo.
String assistantPathForLink(String? link) {
  if (link != null && link.startsWith('/jobseeker/assistant')) {
    final t = resolveAssistantLink(link);
    if (t is RouteLinkTarget) return t.path;
  }
  return '/assistant';
}

/// Card links come from the model's tools: only app paths, http(s) and
/// mailto are followed. Anything else → null (not tappable).
AssistantLinkTarget? resolveAssistantLink(String? raw, {int? jobId}) {
  var url = (raw ?? '').trim();
  if (url.isEmpty) {
    return jobId != null && jobId > 0 ? JobLinkTarget('$jobId') : null;
  }
  // Absolute links to our own site behave like app paths.
  final own = RegExp(r'^https?://(www\.)?nidusjob\.com(?=/|$)',
      caseSensitive: false);
  if (own.hasMatch(url)) {
    url = url.replaceFirst(own, '');
    if (url.isEmpty) url = '/';
  }
  if (RegExp(r'^(https?://|mailto:)', caseSensitive: false).hasMatch(url)) {
    final uri = Uri.tryParse(url);
    return uri == null ? null : ExternalLinkTarget(uri);
  }
  if (!url.startsWith('/') || url.startsWith('//')) return null;

  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final path = uri.path.length > 1 && uri.path.endsWith('/')
      ? uri.path.substring(0, uri.path.length - 1)
      : uri.path;
  final segs = path.split('/').where((s) => s.isNotEmpty).toList();

  // /jobs/<slug>
  if (segs.length == 2 && segs[0] == 'jobs' && segs[1] != 'search-results') {
    return JobLinkTarget(segs[1]);
  }
  // /jobseeker/support/<id>
  if (segs.length == 3 && segs[0] == 'jobseeker' && segs[1] == 'support') {
    return RouteLinkTarget('/support/${segs[2]}');
  }
  // /jobseeker/applied-jobs/<id>/tracker
  if (segs.length == 4 &&
      segs[1] == 'applied-jobs' &&
      segs[3] == 'tracker' &&
      int.tryParse(segs[2]) != null) {
    return RouteLinkTarget('/applications/${segs[2]}/tracker');
  }
  final mapped = webToAppRoutes[path.isEmpty ? '/' : path];
  // Nijo links keep their query (`?c=<chat id>`).
  if (mapped != null && path.startsWith('/jobseeker/assistant') && uri.hasQuery) {
    return RouteLinkTarget('$mapped?${uri.query}');
  }
  if (mapped != null) return RouteLinkTarget(mapped);
  if (path == '/' || path.isEmpty) return const RouteLinkTarget('/');
  // A web page the app doesn't have: open it on the website.
  return ExternalLinkTarget(Uri.parse('$webBase$url'));
}
