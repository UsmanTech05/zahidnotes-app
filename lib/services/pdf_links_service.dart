import 'drive_download_service.dart';

/// One labeled PDF row for the native "PDF Links" card.
///
/// The old card was built from a bare `href="..."` regex, so it had no
/// labels at all, treated one href as one row (a subject's View and
/// Download became two separate rows) and hard-capped at 5 rows. This
/// extractor pairs View + Download by their shared Drive file id and
/// keeps the label that sits next to them in the same row/card.
///
/// Sources (all verified live against zahidnotes.com 2026-11-30):
/// * `syllabus` — Smart Syllabus posts: flex rows, label in
///   `<span style="flex:1;font-weight:600;">`, View + Download anchors
///   in the same row. Placeholders (9th Computer "Coming Soon", 10th
///   Islamic Study `href="#"`) are kept as labeled DISABLED rows
///   (`fileId == null`), never dropped.
/// * `mcq` — MCQ posts: `<div class="*-pdf-card">` with a
///   `*-pdf-label` paragraph and the chapter heading (`<h3>`) just
///   above it. The class prefix is subject-specific (`poultry-pdf-*`,
///   `physics-pdf-*`, …), so only the `-pdf-card` / `-pdf-label`
///   suffix is matched, never the prefix.
/// * `test` — Test Papers posts: `.pdf-row` with the label in
///   `.pdf-info` and an icon-only Download anchor; the View URL lives
///   only in the button's `onclick="openPdfModal('<url>', '<title>')"`
///   (or is rebuilt from the file id — same id in both).
/// * `generic` — anything else: a Drive file id found in an href,
///   an `openPdfModal(...)` call or an `<iframe src>` (Pairing Scheme
///   posts: one `Download PDF` button + a preview iframe, label from
///   the nearest preceding heading). Internal `zn-link` anchors are
///   never Drive links, so they are ignored automatically.
///
/// Always: hrefs are entity-decoded via [DriveLinks] (WordPress stores
/// `&#038;` / `&amp;`), canonical View/Download URLs are rebuilt from
/// the file id, and the card is hidden when a post has zero Drive PDFs
/// (plain Notes posts, generic Guess Papers articles).
class PdfLinkRow {
  /// Label shown above the row's View / Download buttons.
  final String label;

  /// Drive file id, or null for a placeholder row (Coming Soon /
  /// `href="#"`) whose buttons must render disabled.
  final String? fileId;

  /// Which pattern produced this row: `syllabus`, `mcq`, `test`,
  /// `generic`.
  final String source;

  const PdfLinkRow({
    required this.label,
    required this.fileId,
    required this.source,
  });

  bool get available => fileId != null;

  /// Canonical preview URL for the View button (null when unavailable).
  String? get previewUrl => fileId == null
      ? null
      : 'https://drive.google.com/file/d/$fileId/preview';

  /// Canonical download URL for the real in-app download.
  String? get downloadUrl => fileId == null
      ? null
      : 'https://drive.google.com/uc?export=download&id=$fileId';
}

/// Extract labeled PDF rows from a post's `content.rendered` HTML.
///
/// Rows come back in document order. Returns an empty list when the
/// post has no Drive PDFs at all — the caller hides the card then.
List<PdfLinkRow> extractPdfRows(
  String html, {
  String fallbackLabel = 'PDF',
}) {
  // <style> blocks repeat the class names (e.g. `.pdf-row`) without any
  // real rows; <script> blocks hold the modal helper, not links.
  // Both are stripped so they can never be mistaken for content.
  final cleaned = html
      .replaceAll(
        RegExp(r'<style[\s\S]*?</style>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
        '',
      );

  final claimed = <String>{};
  final scored = <({int offset, PdfLinkRow row})>[];

  void add(int offset, PdfLinkRow row) {
    // A placeholder row has no file id, so it cannot collide with
    // another row; a live row is kept only once per file id.
    if (row.fileId != null && !claimed.add(row.fileId!)) return;
    scored.add((offset: offset, row: row));
  }

  // --- 1. Smart Syllabus flex rows -------------------------------------
  // `<div style="display:flex;..."><span>PDF</span><span
  // style="flex:1;font-weight:600;">{LABEL}</span><a>View</a><a>
  // Download</a></div>` — no nested divs inside a row.
  for (final m in RegExp(
    r'<div[^>]*display\s*:\s*flex[^>]*>([\s\S]*?)</div>',
    caseSensitive: false,
  ).allMatches(cleaned)) {
    final inner = m.group(1)!;
    final labelMatch = RegExp(
      r'<span[^>]*flex\s*:\s*1[^>]*>([^<]*)</span>',
      caseSensitive: false,
    ).firstMatch(inner);
    if (labelMatch == null) continue;
    final label = _cleanText(labelMatch.group(1)!);
    if (label.isEmpty) continue;
    final ids = _driveFileIds(inner);
    add(
      m.start,
      PdfLinkRow(
        label: label,
        fileId: ids.isEmpty ? null : ids.first,
        source: 'syllabus',
      ),
    );
  }

  // --- 2. MCQ chapter cards --------------------------------------------
  // `<div class="*-pdf-card"><p class="*-pdf-label">…</p><div
  // class="*-pdf-actions"><a>View</a><a>Download</a></div></div>` — the
  // inner actions div closes first, then the card div.
  for (final m in RegExp(
    r'<div[^>]*-pdf-card[^>]*>([\s\S]*?)</div>\s*</div>',
    caseSensitive: false,
  ).allMatches(cleaned)) {
    final inner = m.group(1)!;
    final ids = _driveFileIds(inner);
    if (ids.isEmpty) continue;
    var label = '';
    final labelMatch = RegExp(
      r'<p[^>]*-pdf-label[^>]*>([\s\S]*?)</p>',
      caseSensitive: false,
    ).firstMatch(inner);
    if (labelMatch != null) label = _cleanText(labelMatch.group(1)!);
    // The full label is the chapter heading just above the card, e.g.
    // "CHAPTER 1 باب نمبر 1 …" — the label paragraph alone has no
    // chapter number.
    final before = cleaned.substring(
      m.start - 800 < 0 ? 0 : m.start - 800,
      m.start,
    );
    final headings = RegExp(
      r'<h[23][^>]*>([\s\S]*?)</h[23]>',
      caseSensitive: false,
    ).allMatches(before).toList();
    if (headings.isNotEmpty) {
      final heading = _cleanText(headings.last.group(1)!);
      if (heading.isNotEmpty) label = heading;
    }
    if (label.isEmpty) label = fallbackLabel;
    add(
      m.start,
      PdfLinkRow(label: label, fileId: ids.first, source: 'mcq'),
    );
  }

  // --- 3. Test Papers rows ----------------------------------------------
  // `<div class="pdf-row"><div class="pdf-info"><span
  // class="pdf-badge">PDF</span><span class="urdu-text">{LABEL}</span>
  // </div><div class="pdf-actions"><button
  // onclick="openPdfModal('<VIEW>', '<TITLE>')">…</button><a
  // href="<DOWNLOAD>">…</a></div></div>` — both buttons icon-only.
  for (final m in RegExp(
    r'<div[^>]*pdf-row[^>]*>([\s\S]*?)</div>\s*</div>',
    caseSensitive: false,
  ).allMatches(cleaned)) {
    final inner = m.group(1)!;
    final ids = _driveFileIds(inner);
    if (ids.isEmpty) continue;
    var label = '';
    final infoMatch = RegExp(
      r'<div[^>]*pdf-info[^>]*>([\s\S]*?)</div>',
      caseSensitive: false,
    ).firstMatch(inner);
    if (infoMatch != null) {
      label = _cleanText(infoMatch.group(1)!);
      // The red "PDF" badge text sits in the same div; drop it.
      if (label.startsWith('PDF')) label = label.substring(3).trim();
    }
    if (label.isEmpty) label = fallbackLabel;
    add(
      m.start,
      PdfLinkRow(label: label, fileId: ids.first, source: 'test'),
    );
  }

  // --- 4. Generic fallback ----------------------------------------------
  // Any Drive file id not already claimed by a row above. Plain hrefs
  // and `openPdfModal(...)` calls are tried first (their label is the
  // nearest preceding heading, e.g. a Pairing Scheme post's "Download
  // … PDF" heading); `<iframe src>` embeds only afterwards, so an
  // iframe never steals the label from the post's own Download button.
  final candidates = <({int offset, String url})>[];
  for (final m in RegExp(
    r'''href="([^"]*drive\.google\.com[^"]*)"''',
    caseSensitive: false,
  ).allMatches(cleaned)) {
    candidates.add((offset: m.start, url: m.group(1)!));
  }
  for (final m in RegExp(
    r"openPdfModal\('([^']*drive\.google\.com[^']*)'",
    caseSensitive: false,
  ).allMatches(cleaned)) {
    candidates.add((offset: m.start, url: m.group(1)!));
  }
  candidates.sort((a, b) => a.offset.compareTo(b.offset));
  for (final candidate in candidates) {
    final fileId = DriveLinks.extractFileId(candidate.url);
    if (fileId == null || claimed.contains(fileId)) continue;
    final before = cleaned.substring(
      candidate.offset - 1500 < 0 ? 0 : candidate.offset - 1500,
      candidate.offset,
    );
    final headings = RegExp(
      r'<h[123][^>]*>([\s\S]*?)</h[123]>',
      caseSensitive: false,
    ).allMatches(before).toList();
    var label = fallbackLabel;
    if (headings.isNotEmpty) {
      final heading = _cleanText(headings.last.group(1)!);
      if (heading.isNotEmpty) label = heading;
    }
    add(
      candidate.offset,
      PdfLinkRow(label: label, fileId: fileId, source: 'generic'),
    );
  }
  for (final m in RegExp(
    r'''<iframe[^>]*src="([^"]*drive\.google\.com[^"]*)"''',
    caseSensitive: false,
  ).allMatches(cleaned)) {
    final fileId = DriveLinks.extractFileId(m.group(1)!);
    if (fileId == null || claimed.contains(fileId)) continue;
    add(
      m.start,
      PdfLinkRow(label: fallbackLabel, fileId: fileId, source: 'generic'),
    );
  }

  scored.sort((a, b) => a.offset.compareTo(b.offset));
  return [for (final s in scored) s.row];
}

/// Remove the Smart Syllabus in-body download section from post HTML.
///
/// The native PDF card already shows exactly these rows (same labels,
/// same files), so the body would otherwise render the site's own
/// table a second time below the card. The section is identified
/// reliably — a `<div style="margin: 2em 0;">` container holding the
/// "Download Smart Syllabus 2027 PDF" heading and the flex rows — and
/// nothing else is touched: verified against all four live syllabus
/// posts (section gone, the separate 5-item subject list and all other
/// content kept) and against MCQ / Test Papers / Notes / Guess /
/// Pairing posts (no match at all). Returns [html] unchanged when the
/// section is not found. Only call this when the card actually shows
/// syllabus rows.
String stripSyllabusDownloadSection(String html) {
  return html.replaceFirst(
    RegExp(
      r'<div[^>]*margin\s*:\s*2em\s+0[^>]*>\s*<h2[^>]*>\s*Download Smart Syllabus 2027 PDF\s*</h2>([\s\S]*?)</div>\s*</div>',
      caseSensitive: false,
    ),
    '',
  );
}

/// Drive file ids (in order) from the hrefs / onclick calls inside a
/// row/card fragment. Entity-encoded hrefs are handled by
/// [DriveLinks.extractFileId]; `href="#"` and folder links yield none.
List<String> _driveFileIds(String fragment) {
  final ids = <String>[];
  for (final m in RegExp(
    r'''href="([^"]+)"''',
    caseSensitive: false,
  ).allMatches(fragment)) {
    final id = DriveLinks.extractFileId(m.group(1)!);
    if (id != null && !ids.contains(id)) ids.add(id);
  }
  for (final m in RegExp(
    r"openPdfModal\('([^']+)'",
    caseSensitive: false,
  ).allMatches(fragment)) {
    final id = DriveLinks.extractFileId(m.group(1)!);
    if (id != null && !ids.contains(id)) ids.add(id);
  }
  return ids;
}

/// Strip tags, decode HTML entities and collapse whitespace.
String _cleanText(String raw) {
  var text = raw.replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = DriveLinks.decodeHtmlEntities(text);
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#39;', "'")
      .replaceAll('&#039;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  text = text.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.parse(m.group(1)!)),
  );
  text = text.replaceAllMapped(
    RegExp(r'&#[xX]([0-9a-fA-F]+);'),
    (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
  );
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}
