import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
// Pre-flight for Bug 1: run the exact CSS parsing flutter_html will run
// while building [Html], ahead of the build and inside try/catch (see
// [preflightHtmlForRender]). The parser lives in flutter_html's src/
// folder, so this is an implementation import — deliberate, not an
// accident: no public API exposes that parse step, and if a future
// flutter_html upgrade moves it, the build fails loudly here instead of
// silently losing the safety net at runtime.
// ignore: implementation_imports
import 'package:flutter_html/src/css_parser.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/drive_download_service.dart';
import '../services/pdf_links_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/post_tile.dart';
import 'quiz_webview_screen.dart';

/// Open a post the right way: a post holding a Quiz Maker quiz only
/// works in a WebView (it needs JavaScript) — everything else opens
/// in the reader. Shared by every list that can hold a quiz topic
/// (search, sections, favourites, downloads) so a quiz never lands
/// on the static reader by accident.
Future<void> openPost(BuildContext context, WpPost post) {
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => postHasQuiz(post)
          ? QuizWebViewScreen(url: post.link, title: post.title)
          : PostDetailScreen(post: post),
    ),
  );
}

/// Strip layout the in-app HTML renderer cannot do.
///
/// flutter_html 3.0.0 has three holes that break post content:
///
/// 1. Percentage widths: `expressionToLengthOrPercent` has no
///    `PercentageTerm` branch, so `width: 100%` parses to `Width(0)`
///    — the element's text is then laid out in a 0px-wide box. (The
///    "Must Read:" interlink boxes at the end of the online-test main
///    posts, e.g. post 16042, sit inside `width: 100%` divs, inline
///    and via an embedded `<style>` class rule.)
/// 2. Flexbox/grid: `display: flex/grid` exist in the enum but are
///    marked "Not supported" — a flex element's children collapse
///    the same way.
///
/// Both are rewritten to plain block layout, which keeps every word
/// and link, stacked vertically — how the same boxes look on a phone
/// browser anyway. Only the `display`/`width`/`height` declarations
/// are touched; colours, borders and padding from the site's classes
/// are kept. (`max-width`/`min-width` need no handling — flutter_html
/// ignores them entirely — and percentage `font-size` IS parsed
/// correctly, so it is left alone.)
///
/// 3. CSS at-rules in `<style>` blocks crash flutter_html 3.0.0's CSS
///    visitor outright (Bug 1): its `DeclarationVisitor` keeps the
///    current property in a `late` field that is only set when a plain
///    declaration is visited — but csslib's visitor walks an `@media`
///    rule's media query (e.g. `max-width:767px`) BEFORE its inner
///    rules, so a `<style>` block that starts with (or consists only
///    of) an `@media` rule throws `LateInitializationError: Field
///    '_currentProperty' has not been initialized` while [Html] builds
///    — the whole body becomes the red error screen. Pairing Scheme
///    posts carry exactly such a block: the Drive PDF preview's
///    responsive snippet, e.g. post 26690
///    `@media (max-width:767px){.elementor-widget-html
///    iframe{width:100%!important;height:480px!important;}}`
///    (posts 26900/26891/26947 carry the same snippet with
///    `.wp-block-html`). The `@keyframes` block selectors and `@import`
///    media queries reach the same unguarded code path, so EVERY
///    at-rule is stripped from `<style>` blocks here. Plain rule sets
///    are kept verbatim — flutter_html only ever applies those (an
///    at-rule's inner rules are stored under the at-rule's own text,
///    which never matches an element selector), so stripping them
///    loses no rendering; the Drive preview itself is covered by the
///    PDF Links card above the body. A post whose `@media` comes AFTER
///    plain rules (e.g. Test Papers 13297) never crashed, because the
///    first declaration had already set the field — the crash depends
///    on rule ORDER inside the joined `<style>` text, which is why it
///    looked like one post was broken and the rest were fine.
String sanitizeHtmlForRender(String html) {
  var out = html
      .replaceAllMapped(
        RegExp(r'display\s*:\s*inline-flex\b', caseSensitive: false),
        (_) => 'display:inline-block',
      )
      .replaceAllMapped(
        RegExp(r'display\s*:\s*inline-grid\b', caseSensitive: false),
        (_) => 'display:inline-block',
      )
      .replaceAllMapped(
        RegExp(r'display\s*:\s*flex\b', caseSensitive: false),
        (_) => 'display:block',
      )
      .replaceAllMapped(
        RegExp(r'display\s*:\s*grid\b', caseSensitive: false),
        (_) => 'display:block',
      );
  // Percentage width/height parse to 0 (see above) — drop them so the
  // element sizes naturally (full width for a block). The lookbehind
  // keeps `max-width`, `min-width` and `border-width` untouched.
  out = out
      .replaceAllMapped(
        RegExp(r'(?<![\w-])width\s*:\s*[\d.]+\s*%', caseSensitive: false),
        (_) => 'width:auto',
      )
      .replaceAllMapped(
        RegExp(r'(?<![\w-])height\s*:\s*[\d.]+\s*%', caseSensitive: false),
        (_) => 'height:auto',
      );
  // At-rules in <style> blocks crash the reader (see 3 above) — strip
  // them, keeping plain rule sets untouched.
  out = out.replaceAllMapped(
    RegExp(r'<style[^>]*>(.*?)</style>', caseSensitive: false, dotAll: true),
    (m) => '<style>${_stripCssAtRules(m.group(1)!)}</style>',
  );
  return out;
}

/// Remove every CSS at-rule (`@media`, `@keyframes`, `@import`,
/// `@supports`, `@font-face`, `@page`, `@document`, `@charset`,
/// `@namespace`, vendor-prefixed variants, ...) from a `<style>` block's
/// contents, keeping plain rule sets verbatim.
///
/// A block at-rule is skipped from its `@name` through its prelude
/// (`@media (max-width:767px)` — the prelude can hold parentheses,
/// strings and comments, but never a bare `;` or `{`) to its matching
/// closing brace (braces nested inside it are counted); a statement
/// at-rule (`@import ...;`) is skipped to its terminating `;`. CSS
/// comments and quoted strings are copied through untouched (and skipped
/// over while scanning) so an `@`, a brace or a semicolon inside them is
/// never mistaken for a rule boundary. Anything that is not a
/// well-formed at-rule (a bare `@` with no rule name after it) is kept.
String _stripCssAtRules(String css) {
  final out = StringBuffer();

  // Index just past a CSS comment or quoted string starting at [i],
  // or null if neither starts there.
  int? skipLiteral(int i) {
    if (css.startsWith('/*', i)) {
      final end = css.indexOf('*/', i + 2);
      return end == -1 ? css.length : end + 2;
    }
    final ch = css[i];
    if (ch == '"' || ch == "'") {
      var j = i + 1;
      while (j < css.length && css[j] != ch) {
        if (css[j] == '\\') j++;
        j++;
      }
      return j < css.length ? j + 1 : j;
    }
    return null;
  }

  var i = 0;
  var skipDepth = 0; // > 0 while inside a skipped at-rule block.
  while (i < css.length) {
    final litEnd = skipLiteral(i);
    if (litEnd != null) {
      if (skipDepth == 0) out.write(css.substring(i, litEnd));
      i = litEnd;
      continue;
    }
    final ch = css[i];
    if (skipDepth > 0) {
      if (ch == '{') skipDepth++;
      if (ch == '}') skipDepth--;
      i++;
      continue;
    }
    if (ch == '@') {
      final name =
          RegExp(r'@-?[a-zA-Z]+(?:-[a-zA-Z]+)*').matchAsPrefix(css, i);
      if (name != null) {
        // Scan the prelude to the opening brace (block rule) or the
        // terminating semicolon (statement rule).
        var j = name.end;
        var parens = 0;
        var isBlock = false;
        var done = false;
        while (j < css.length && !done) {
          final end = skipLiteral(j);
          if (end != null) {
            j = end;
            continue;
          }
          final p = css[j];
          if (p == '(') {
            parens++;
          } else if (p == ')') {
            if (parens > 0) parens--;
          } else if (parens == 0 && p == '{') {
            isBlock = true;
            done = true;
          } else if (parens == 0 && p == ';') {
            done = true;
          }
          if (!done) j++;
        }
        if (isBlock) {
          skipDepth = 1;
          i = j + 1;
        } else {
          i = j < css.length && css[j] == ';' ? j + 1 : j;
        }
        continue;
      }
      // A bare '@' that starts no rule: keep it.
    }
    out.write(ch);
    i++;
  }
  return out.toString();
}

/// True when the CSS flutter_html is about to parse for [html] parses
/// without throwing: the joined contents of every `<style>` block (the
/// same join flutter_html's `styleTree` does) through [parseExternalCss],
/// and every inline `style="..."` attribute through [inlineCssToStyle].
/// Any throw — the Bug 1 `LateInitializationError` or any other visitor
/// failure on markup nobody has seen yet — returns false instead of
/// propagating.
bool _cssParsesCleanly(String html) {
  try {
    final styleContents = RegExp(
      r'<style[^>]*>(.*?)(?:</style>|$)',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html).map((m) => m.group(1) ?? '').join();
    parseExternalCss(styleContents, null);
    final inlineStyles = RegExp(
      r'''\sstyle\s*=\s*("[^"]*"|'[^']*')''',
      caseSensitive: false,
    ).allMatches(html).map((m) {
      final raw = m.group(1)!;
      return raw.substring(1, raw.length - 1);
    });
    for (final inline in inlineStyles) {
      inlineCssToStyle(inline, null);
    }
    return true;
  } catch (_) {
    return false;
  }
}

String _stripStyleBlocks(String html) => html.replaceAll(
      RegExp(
        r'<style[^>]*>(.*?)(?:</style>|$)',
        caseSensitive: false,
        dotAll: true,
      ),
      '',
    );

String _stripInlineStyles(String html) => html.replaceAll(
      RegExp(r'''\sstyle\s*=\s*("[^"]*"|'[^']*')''', caseSensitive: false),
      '',
    );

/// Safety net for the post body: returns HTML that is proven safe to hand
/// to [Html], or null when even the degraded form cannot be proven safe
/// (the caller then renders plain text instead — see [_SafeHtml]).
///
/// The HTML is first checked as-is; if its CSS would throw inside
/// flutter_html, it is degraded — every `<style>` block and every inline
/// style is dropped, which only costs cosmetic class styling (text,
/// tables, images and links all survive, and the PDF Links / ALP cards
/// above the body are unaffected) — and re-checked. [sanitizeHtmlForRender]
/// already removes the known crashing at-rules, so the degraded path
/// should only ever trigger on CSS nobody has seen yet.
String? preflightHtmlForRender(String html) {
  try {
    if (_cssParsesCleanly(html)) return html;
    final stripped = _stripInlineStyles(_stripStyleBlocks(html));
    if (_cssParsesCleanly(stripped)) return stripped;
    return null;
  } catch (_) {
    return null;
  }
}

/// Last-resort plain-text rendering of post HTML: tags stripped, entities
/// decoded, whitespace collapsed. Used only when even the degraded HTML
/// cannot be proven safe for [Html].
String plainTextFromHtml(String html) {
  var text = html.replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = text.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) {
      final code = int.tryParse(m.group(1)!);
      if (code == null || code < 0 || code > 0x10FFFF) return '';
      return String.fromCharCode(code);
    },
  );
  text = text.replaceAllMapped(
    RegExp(r'&#x([0-9a-fA-F]+);'),
    (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      if (code == null || code < 0 || code > 0x10FFFF) return '';
      return String.fromCharCode(code);
    },
  );
  const entities = {
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&apos;': "'",
    '&#039;': "'",
    '&nbsp;': ' ',
    '&mdash;': '—',
    '&ndash;': '–',
    '&rsquo;': '’',
    '&lsquo;': '‘',
    '&rdquo;': '”',
    '&ldquo;': '“',
  };
  entities.forEach((k, v) => text = text.replaceAll(k, v));
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Body renderer that can never red-screen the reader.
///
/// Flutter has no per-widget error boundary: an exception thrown while
/// [Html] builds (e.g. flutter_html's CSS visitor crashing on a `<style>`
/// block — Bug 1) is caught by the framework and replaced with the red
/// error screen. So the CSS flutter_html is about to parse is pre-run
/// here, in try/catch, BEFORE [Html] is built: [preflightHtmlForRender]
/// proves the HTML safe (degrading it first if needed), and only if even
/// the degraded form cannot be proven safe does this render the body as
/// plain text. Either way the PDF Links / ALP cards above the body keep
/// working, so the PDF preview stays one tap away on the View button.
class _SafeHtml extends StatefulWidget {
  final String data;
  final OnTap? onLinkTap;
  final Map<String, Style> style;

  const _SafeHtml({
    required this.data,
    required this.onLinkTap,
    required this.style,
  });

  @override
  State<_SafeHtml> createState() => _SafeHtmlState();
}

class _SafeHtmlState extends State<_SafeHtml> {
  String? _checkedHtml;

  @override
  void initState() {
    super.initState();
    _checkedHtml = preflightHtmlForRender(widget.data);
  }

  @override
  void didUpdateWidget(covariant _SafeHtml oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _checkedHtml = preflightHtmlForRender(widget.data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final html = _checkedHtml;
    if (html == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This post could not be shown formatted — showing plain text instead.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            plainTextFromHtml(widget.data),
            style: const TextStyle(fontSize: 16, height: 1.55),
          ),
        ],
      );
    }
    return Html(
      data: html,
      onLinkTap: widget.onLinkTap,
      style: widget.style,
    );
  }
}

/// Post reader — notes, test papers, MCQs, syllabus sab isi mein
/// khulte hain. HTML content app ke andar render hota hai.
///
/// * PDF / Google Drive links — bahar browser mein khulte hain.
/// * Website ke andar ke post links — app ke andar hi khulte hain.
/// * Favourite aur offline save yahan se hota hai.
///
/// `embedded: true` ho to sirf content dikhta hai (Subject screen
/// ke Syllabus tab ke liye — wahan apna Scaffold nahi chahiye).
class PostDetailScreen extends StatefulWidget {
  final WpPost post;
  final bool embedded;

  const PostDetailScreen({
    super.key,
    required this.post,
    this.embedded = false,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final ApiService _api = ApiService();
  bool _isFavourite = false;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final fav = await StorageService.isFavourite(widget.post.id);
    final off = await StorageService.isSavedOffline(widget.post.id);
    if (mounted) {
      setState(() {
        _isFavourite = fav;
        _isOffline = off;
      });
    }
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  /// Labeled PDF / Drive rows for the native card — see
  /// [extractPdfRows] (lib/services/pdf_links_service.dart). The old
  /// bare-href regex is gone: it had no labels, split one subject's
  /// View + Download into two rows and capped at 5.
  List<PdfLinkRow> _pdfRows() =>
      extractPdfRows(widget.post.content, fallbackLabel: widget.post.title);

  /// ALP subject posts carry Download-only cards as plain HTML buttons:
  /// `<button ... data-file-id="...">Download</button>`, label in the
  /// preceding `...-label` div. The website runs a 15-second two-tap JS
  /// gate on them; flutter_html does not run that JS, so the app renders
  /// its own native cards (see _alpCard) with the same gate.
  List<({String label, String fileId})> _alpFiles() {
    final matches = RegExp(
      r'<div[^>]*-label[^>]*>([^<]+)</div>[\s\S]{0,400}?data-file-id="([A-Za-z0-9_-]+)"',
    ).allMatches(widget.post.content);
    final seen = <String>{};
    return [
      for (final m in matches)
        if (seen.add(m.group(2)!))
          (label: m.group(1)!.trim(), fileId: m.group(2)!),
    ];
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// View: canonical Drive preview, external browser mein — website
  /// jaisa hi (View button hamesha instant preview tha).
  void _viewDriveFile(String rawUrl) {
    final preview = DriveLinks.previewUrlFor(rawUrl);
    if (preview == null) {
      _showMessage(
        'This file link is broken — no file found. '
        'Please open the post on the website.',
      );
      return;
    }
    _openExternal(preview);
  }

  /// Download: kabhi browser nahi — file asal mein phone mein
  /// download hoti hai (Downloads folder), progress ke saath.
  Future<void> _downloadDriveFile({
    required String rawUrl,
    required String fileName,
  }) async {
    final fileId = DriveLinks.extractFileId(rawUrl);
    if (fileId == null) {
      _showMessage(
        'This download link is broken — no file found. '
        'Please open the post on the website.',
      );
      return;
    }
    await _runDownload(fileId: fileId, fileName: fileName);
  }

  /// Progress dialog ke saath download chalao; Cancel bhi milta hai.
  Future<void> _runDownload({
    required String fileId,
    required String fileName,
  }) async {
    final progress = ValueNotifier<double>(0);
    String? taskId;
    var cancelled = false;
    var dialogOpen = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Downloading'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<double>(
                valueListenable: progress,
                builder: (_, value, __) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: value <= 0 ? null : value,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      value <= 0
                          ? 'Starting…'
                          : '${(value * 100).round()}%',
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                cancelled = true;
                dialogOpen = false;
                if (taskId != null) {
                  DriveDownloadService().cancel(taskId!);
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );

    final outcome = await DriveDownloadService().downloadPdf(
      fileId: fileId,
      fileName: fileName,
      onProgress: (value) => progress.value = value,
      onTaskId: (id) => taskId = id,
    );
    progress.dispose();

    if (!mounted || cancelled) return;
    if (dialogOpen) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (outcome.ok) {
      _showMessage(
        outcome.inDownloads
            ? 'Downloaded — find it in Downloads / ZahidNotes.'
            : 'Downloaded — saved in the app (could not move it to '
                'Downloads).',
      );
    } else if (!outcome.cancelled) {
      _showMessage(outcome.error ?? 'Download failed. Please try again.');
    }
  }

  Future<void> _openExternal(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _handleLink(String? url, [String linkClass = '']) {
    if (url == null || url.isEmpty) return;
    if (DriveLinks.isDriveUrl(url)) {
      // Download anchors (class `...-download` ya `uc?export=download`)
      // asal file download karte hain; View anchors canonical preview
      // kholte hain. Kabhi raw (entity-encoded) href browser ko nahi
      // diya jata — wohi HTTP 400 ka cause tha.
      final decoded = DriveLinks.decodeHtmlEntities(url);
      final isDownload = linkClass.contains('download') ||
          decoded.contains('uc?export=download');
      if (isDownload) {
        _downloadDriveFile(
          rawUrl: url,
          fileName: widget.post.title,
        );
      } else {
        _viewDriveFile(url);
      }
      return;
    }
    if (url.toLowerCase().endsWith('.pdf')) {
      _openExternal(url);
      return;
    }
    if (url.startsWith('https://zahidnotes.com')) {
      final segments = Uri.parse(url).pathSegments;
      if (segments.isNotEmpty) {
        final slug = segments.last;
        _api.fetchPostBySlug(slug).then((post) {
          if (post != null && mounted) {
            // A post holding a Quiz Maker quiz only works in a WebView
            // (it needs JavaScript) — never as static HTML.
            if (postHasQuiz(post)) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizWebViewScreen(
                    url: post.link,
                    title: post.title,
                  ),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PostDetailScreen(post: post),
                ),
              );
            }
          } else {
            _openExternal(url);
          }
        });
        return;
      }
    }
    _openExternal(url);
  }

  Future<void> _toggleFavourite() async {
    final nowFav = await StorageService.toggleFavourite(widget.post);
    if (mounted) {
      setState(() => _isFavourite = nowFav);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nowFav ? 'Saved to Favourites.' : 'Removed from Favourites.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleOffline() async {
    final nowSaved = await StorageService.toggleOffline(widget.post);
    if (mounted) {
      setState(() => _isOffline = nowSaved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nowSaved
                ? 'Saved offline — find it in Downloads.'
                : 'Removed from offline downloads.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _content(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          IconButton(
            icon: Icon(
              _isFavourite ? Icons.favorite : Icons.favorite_border,
            ),
            tooltip: 'Favourite',
            onPressed: _toggleFavourite,
          ),
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open in Browser',
            onPressed: () => _openExternal(widget.post.link),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _content(context)),
          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final pdfRows = _pdfRows();
    final alpFiles = _alpFiles();
    // The native card already shows the syllabus download rows, so the
    // site's own copy of that section is hidden from the body below
    // it — otherwise every subject would appear twice. Only the
    // syllabus section is ever removed (see stripSyllabusDownloadSection);
    // MCQ / Test Papers / Pairing bodies keep their own cards as-is.
    var bodyHtml = sanitizeHtmlForRender(widget.post.content);
    if (pdfRows.any((row) => row.source == 'syllabus')) {
      bodyHtml = stripSyllabusDownloadSection(bodyHtml);
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.post.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  widget.post.date.isNotEmpty
                      ? widget.post.date.substring(0, 10)
                      : '',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.language,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              const Flexible(
                child: Text(
                  'zahidnotes.com',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.divider),
          const AdSlot(),
          const SizedBox(height: 4),
          if (postHasQuiz(widget.post)) _quizCard(),
          if (pdfRows.isNotEmpty) _pdfCard(pdfRows),
          if (alpFiles.isNotEmpty) _alpCard(alpFiles),
          // _SafeHtml pre-flights the CSS flutter_html is about to parse
          // and degrades to plain text instead of ever red-screening
          // (Bug 1); see its doc comment.
          _SafeHtml(
            data: bodyHtml,
            onLinkTap: (url, attributes, _) =>
                _handleLink(url, attributes['class'] ?? ''),
            style: {
              'body': Style(fontSize: FontSize(16), lineHeight: LineHeight(1.55)),
              'p': Style(margin: Margins.only(bottom: 12)),
              'h1': Style(fontSize: FontSize(22)),
              'h2': Style(fontSize: FontSize(20)),
              'h3': Style(fontSize: FontSize(18)),
              'a': Style(
                color: AppColors.primaryRed,
                textDecoration: TextDecoration.underline,
              ),
              'img': Style(
                margin: Margins.symmetric(vertical: 8),
              ),
              'table': Style(
                border: Border.all(color: AppColors.divider),
              ),
              'th': Style(
                backgroundColor: AppColors.primaryRed,
                color: Colors.white,
                padding: HtmlPaddings.all(8),
              ),
              'td': Style(padding: HtmlPaddings.all(8)),
            },
          ),
          const AdSlot(),
          _relatedPosts(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleOffline,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    _isOffline
                        ? Icons.download_done
                        : Icons.download_outlined,
                  ),
                  label: Text(
                    _isOffline ? 'Saved Offline' : 'Save Offline',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openExternal(widget.post.link),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_browser),
                  label: const Text(
                    'View on Website',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// Related posts — same first category, live API se.
  Widget _relatedPosts() {
    if (widget.post.categories.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<List<WpPost>>(
      future: ApiService()
          .fetchPosts(categoryId: widget.post.categories.first, perPage: 6),
      builder: (context, snapshot) {
        final posts = (snapshot.data ?? [])
            .where((p) => p.id != widget.post.id)
            .take(4)
            .toList();
        if (posts.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Related Resources',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            for (final post in posts)
              PostTile(post: post, onTap: () => openPost(context, post)),
            const AdSlot(),
          ],
        );
      },
    );
  }

  /// Prominent entry point for a topic that holds a real quiz.
  Widget _quizCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.quiz_outlined, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Online Test — Ready',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'This topic has an interactive quiz. Tap below to start it.',
            style: TextStyle(color: Colors.white70, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuizWebViewScreen(
                      url: widget.post.link,
                      title: widget.post.title,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Start Online Test'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryRed,
                padding: const EdgeInsets.symmetric(vertical: 13),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Native PDF Links card — one labeled row per file ("Subject Name"
  /// above its View / Download buttons, like the ALP card and the
  /// website's own rows). Never a bare unlabeled row, and no row cap:
  /// a syllabus post shows all 8–10 subjects. Placeholder rows
  /// (Coming Soon / `href="#"`) render labeled with disabled buttons.
  Widget _pdfCard(List<PdfLinkRow> rows) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: AppColors.primaryRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'PDF Links',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (!row.available) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.textMuted.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Coming Soon',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: row.available
                              ? () => _viewDriveFile(row.previewUrl!)
                              : null,
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('View'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: row.available
                              ? () => _downloadDriveFile(
                                    rawUrl: row.downloadUrl!,
                                    fileName:
                                        DriveLinks.fileNameFor(row.label),
                                  )
                              : null,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Download'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.darkRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// ALP Test Papers — website wali cards, native 15-second two-tap
  /// gate ke saath (pehla tap: 15s countdown; doosra tap 'Download
  /// Now': asal download). Sirf Download hota hai, View nahi — website
  /// par bhi in cards mein View nahi hai.
  Widget _alpCard(List<({String label, String fileId})> files) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: AppColors.primaryRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'ALP Test Papers',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final file in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      file.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textDark,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AlpDownloadButton(
                    label: file.label,
                    fileId: file.fileId,
                    onDownload: ({required String fileId, required String fileName}) =>
                        _runDownload(fileId: fileId, fileName: fileName),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// ALP Download button — website ke 15-second two-tap gate ka native
/// version: pehla tap 15s countdown shuru karta hai (button disabled),
/// countdown khatam hone par button 'Download Now' ban jata hai aur
/// doosra tap asal download chalata hai. Website ke JS jaisa hi.
class _AlpDownloadButton extends StatefulWidget {
  final String label;
  final String fileId;
  final Future<void> Function({
    required String fileId,
    required String fileName,
  }) onDownload;

  const _AlpDownloadButton({
    required this.label,
    required this.fileId,
    required this.onDownload,
  });

  @override
  State<_AlpDownloadButton> createState() => _AlpDownloadButtonState();
}

class _AlpDownloadButtonState extends State<_AlpDownloadButton> {
  static const _waitSeconds = 15;
  Timer? _timer;
  var _secondsLeft = 0;
  var _ready = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onPressed() {
    if (_ready) {
      setState(() {
        _ready = false;
        _secondsLeft = 0;
      });
      widget.onDownload(fileId: widget.fileId, fileName: widget.label);
      return;
    }
    if (_secondsLeft > 0) return;
    setState(() => _secondsLeft = _waitSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          timer.cancel();
          _ready = true;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final counting = _secondsLeft > 0;
    return ElevatedButton.icon(
      onPressed: counting ? null : _onPressed,
      icon: const Icon(Icons.download_outlined, size: 18),
      label: Text(
        _ready
            ? 'Download Now'
            : counting
                ? 'Please wait ${_secondsLeft}s...'
                : 'Download',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.darkRed,
      ),
    );
  }
}
