import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/drive_download_service.dart';
import '../services/pdf_links_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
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
/// flutter_html 3.0.0 has two layout holes that collapse post content
/// to ZERO width, so its text renders one character per line (Bug 2):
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
  return out;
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
      body: _content(context),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.post.title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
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
          if (postHasQuiz(widget.post)) _quizCard(),
          if (pdfRows.isNotEmpty) _pdfCard(pdfRows),
          if (alpFiles.isNotEmpty) _alpCard(alpFiles),
          Html(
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
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleOffline,
                  icon: Icon(
                    _isOffline
                        ? Icons.download_done
                        : Icons.download_outlined,
                  ),
                  label: Text(
                    _isOffline ? 'Saved Offline' : 'Save Offline',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openExternal(widget.post.link),
                  icon: const Icon(Icons.open_in_browser),
                  label: const Text('View on Website'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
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
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.picture_as_pdf_outlined,
                color: AppColors.primaryRed,
              ),
              SizedBox(width: 8),
              Text(
                'PDF Links',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.picture_as_pdf_outlined,
                color: AppColors.primaryRed,
              ),
              SizedBox(width: 8),
              Text(
                'ALP Test Papers',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final file in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      file.label,
                      style: const TextStyle(fontSize: 14),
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
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.darkRed,
      ),
    );
  }
}
