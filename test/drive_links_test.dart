import 'package:flutter_test/flutter_test.dart';
import 'package:zahidnotes_app/services/drive_download_service.dart';

/// Regression test for Bug 1 (Notes download 400).
/// All hrefs below are REAL values fetched live from zahidnotes.com
/// (2026-11-30) — pairing-scheme posts use `&#038;`, MCQ posts use
/// `&amp;`, View links use `/file/d/<id>/view`.
void main() {
  test('&#038; form: id is extracted, canonical download built', () {
    const raw =
        'https://drive.google.com/uc?export=download&#038;id=1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC';
    expect(
      DriveLinks.extractFileId(raw),
      '1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC',
    );
    expect(
      DriveLinks.downloadUrlFor(raw),
      'https://drive.google.com/uc?export=download&id=1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC',
    );
    expect(
      DriveLinks.previewUrlFor(raw),
      'https://drive.google.com/file/d/1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC/preview',
    );
  });

  test('&amp; form: id is extracted, canonical download built', () {
    const raw =
        'https://drive.google.com/uc?export=download&amp;id=1zfqPNbRZoWQC8uCNRiegL10XqleUww_W';
    expect(
      DriveLinks.extractFileId(raw),
      '1zfqPNbRZoWQC8uCNRiegL10XqleUww_W',
    );
    expect(
      DriveLinks.downloadUrlFor(raw),
      'https://drive.google.com/uc?export=download&id=1zfqPNbRZoWQC8uCNRiegL10XqleUww_W',
    );
  });

  test('/file/d/ view form: id is extracted', () {
    const raw =
        'https://drive.google.com/file/d/1zfqPNbRZoWQC8uCNRiegL10XqleUww_W/view?usp=drive_link';
    expect(
      DriveLinks.extractFileId(raw),
      '1zfqPNbRZoWQC8uCNRiegL10XqleUww_W',
    );
    expect(
      DriveLinks.previewUrlFor(raw),
      'https://drive.google.com/file/d/1zfqPNbRZoWQC8uCNRiegL10XqleUww_W/preview',
    );
  });

  test('double-encoded entities are fully decoded', () {
    const raw =
        'https://drive.google.com/uc?export=download&amp;amp;id=1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC';
    expect(
      DriveLinks.extractFileId(raw),
      '1FiItTjmM2D_BwCr0PMFfzp0yjZk2lToC',
    );
  });

  test('no id -> null (never hand a broken link to the browser)', () {
    expect(DriveLinks.extractFileId('https://drive.google.com/drive/folders/abc'), isNull);
    expect(DriveLinks.downloadUrlFor('https://drive.google.com/uc?export=download'), isNull);
    expect(DriveLinks.previewUrlFor('https://example.com/x.pdf'), isNull);
  });

  test('fileNameFor sanitizes labels', () {
    expect(
      DriveLinks.fileNameFor('Chapter 1 ALP Test Paper'),
      'Chapter 1 ALP Test Paper.pdf',
    );
    expect(DriveLinks.fileNameFor('A/B: Test?'), 'AB Test.pdf');
    expect(DriveLinks.fileNameFor('  '), 'ZahidNotes PDF.pdf');
  });
}
