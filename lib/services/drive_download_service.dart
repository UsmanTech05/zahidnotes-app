import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';

/// Google Drive link handling + real file downloads.
///
/// ROOT CAUSE (verified 2026-11-30 against live zahidnotes.com posts):
/// WordPress stores Drive links with the `&` HTML-entity-encoded, e.g.
///   https://drive.google.com/uc?export=download&#038;id=1FiI...
///   https://drive.google.com/uc?export=download&amp;id=1zfq...
/// The old code handed that raw string straight to the browser.
/// URI parsers treat `&#038;` as a `#` fragment start (the query becomes
/// just `export=download&` and the `id` is lost) and `&amp;` as the param
/// name `amp;id` (so there is no `id` param either). Google receives
/// `uc?export=download` with NO id and answers HTTP 400. Both raw forms
/// were curled live and returned 400; the canonical forms return 303
/// (download) / 200 (preview), and the canonical download returns a real
/// PDF (300 KB, application/octet-stream).
///
/// This service therefore ALWAYS decodes entities first, extracts the
/// file id, and only ever uses the canonical URLs. A Download NEVER
/// opens a browser: the file is downloaded to the phone's Downloads
/// folder (via MediaStore on Android 10+) with in-app progress.
class DriveLinks {
  static final _fileIdFromPath = RegExp(r'/file/d/([A-Za-z0-9_-]+)');
  static final _fileIdFromQuery = RegExp(r'[?&]id=([A-Za-z0-9_-]+)');

  /// Decode the HTML entities WordPress puts in stored hrefs.
  /// Looped so double-encoded values (`&amp;amp;`, `&amp;#038;`, ...)
  /// are fully decoded too.
  static String decodeHtmlEntities(String input) {
    var decoded = input;
    for (var i = 0; i < 5; i++) {
      final next = decoded
          .replaceAll('&#038;', '&')
          .replaceAll('&#38;', '&')
          .replaceAll('&#x26;', '&')
          .replaceAll('&#X26;', '&')
          .replaceAll('&amp;', '&');
      if (next == decoded) break;
      decoded = next;
    }
    return decoded;
  }

  static bool isDriveUrl(String rawUrl) =>
      decodeHtmlEntities(rawUrl).contains('drive.google.com');

  /// Extract the Drive file id from any stored form:
  /// `/file/d/<id>/view?...`, `uc?export=download&id=<id>`,
  /// `/open?id=<id>` — with the `&` entity-encoded or not.
  /// Returns null when no id can be found (folder links, junk links).
  static String? extractFileId(String rawUrl) {
    final url = decodeHtmlEntities(rawUrl);
    return _fileIdFromPath.firstMatch(url)?.group(1) ??
        _fileIdFromQuery.firstMatch(url)?.group(1);
  }

  /// Canonical download URL — the ONLY form ever handed to a downloader.
  /// Null when no file id can be extracted.
  static String? downloadUrlFor(String rawUrl) {
    final fileId = extractFileId(rawUrl);
    if (fileId == null) return null;
    return 'https://drive.google.com/uc?export=download&id=$fileId';
  }

  /// Canonical in-browser preview URL (what the View button opens).
  /// Null when no file id can be extracted.
  static String? previewUrlFor(String rawUrl) {
    final fileId = extractFileId(rawUrl);
    if (fileId == null) return null;
    return 'https://drive.google.com/file/d/$fileId/preview';
  }

  /// Turn a post title / card label into a safe `.pdf` file name.
  static String fileNameFor(String label) {
    var name = label
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (name.isEmpty) name = 'ZahidNotes PDF';
    if (name.length > 80) name = name.substring(0, 80).trim();
    if (!name.toLowerCase().endsWith('.pdf')) name = '$name.pdf';
    return name;
  }
}

/// Result of a real file download.
class DownloadOutcome {
  final bool ok;
  final bool cancelled;

  /// Where the file ended up: the public Downloads folder when
  /// [inDownloads] is true, otherwise the app's private storage.
  final String? savedPath;
  final bool inDownloads;

  /// Human-readable error when [ok] is false.
  final String? error;

  const DownloadOutcome._({
    required this.ok,
    required this.cancelled,
    this.savedPath,
    required this.inDownloads,
    this.error,
  });

  factory DownloadOutcome.success({
    required String savedPath,
    required bool inDownloads,
  }) =>
      DownloadOutcome._(
        ok: true,
        cancelled: false,
        savedPath: savedPath,
        inDownloads: inDownloads,
      );

  factory DownloadOutcome.failure(String error, {bool cancelled = false}) =>
      DownloadOutcome._(
        ok: false,
        cancelled: cancelled,
        inDownloads: false,
        error: error,
      );
}

/// Downloads a Drive PDF to the phone — never via the browser.
///
/// Flow: canonical `uc?export=download&id=...` -> app storage (with
/// progress) -> moved into the public Downloads folder
/// (`Downloads/ZahidNotes/`) via MediaStore, so the file is visible in
/// the phone's Files/Downloads app. If the move fails, the file is still
/// kept in app storage and the outcome says so honestly.
class DriveDownloadService {
  static const _sharedDir = 'ZahidNotes';

  Future<DownloadOutcome> downloadPdf({
    required String fileId,
    required String fileName,
    required void Function(double progress) onProgress,
    void Function(String taskId)? onTaskId,
  }) async {
    final taskId = 'zn-$fileId-${DateTime.now().millisecondsSinceEpoch}';
    final task = DownloadTask(
      taskId: taskId,
      url: 'https://drive.google.com/uc?export=download&id=$fileId',
      filename: DriveLinks.fileNameFor(fileName),
      directory: _sharedDir,
      baseDirectory: BaseDirectory.applicationDocuments,
      updates: Updates.statusAndProgress,
      retries: 2,
    );
    onTaskId?.call(taskId);

    late final TaskStatusUpdate result;
    try {
      result = await FileDownloader().download(
        task,
        onProgress: onProgress,
      );
    } catch (e) {
      debugPrint('Drive download error: $e');
      return DownloadOutcome.failure('Download failed. Please try again.');
    }

    switch (result.status) {
      case TaskStatus.complete:
        break;
      case TaskStatus.notFound:
        return DownloadOutcome.failure(
          'File not found on Google Drive. The link may be outdated.',
        );
      case TaskStatus.canceled:
        return DownloadOutcome.failure(
          'Download cancelled.',
          cancelled: true,
        );
      default:
        final detail = result.exception?.description;
        return DownloadOutcome.failure(
          detail != null && detail.isNotEmpty
              ? 'Download failed: $detail'
              : 'Download failed. Please check your internet and try again.',
        );
    }

    // Google sometimes answers a virus-scan warning page instead of the
    // file (large files). That is an HTML page, not a PDF — never save
    // it as one.
    if ((result.mimeType ?? '').contains('text/html')) {
      return DownloadOutcome.failure(
        'Google Drive could not serve this file directly. '
        'Please try View instead.',
      );
    }

    final sharedPath = await FileDownloader().moveToSharedStorage(
      task,
      SharedStorage.downloads,
      directory: _sharedDir,
      mimeType: 'application/pdf',
    );
    if (sharedPath != null) {
      return DownloadOutcome.success(
        savedPath: sharedPath,
        inDownloads: true,
      );
    }
    // Download itself worked; only the move to public Downloads failed.
    final appPath = await task.filePath();
    return DownloadOutcome.success(
      savedPath: appPath,
      inDownloads: false,
    );
  }

  Future<void> cancel(String taskId) =>
      FileDownloader().cancelTaskWithId(taskId);
}
