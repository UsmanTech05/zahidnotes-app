import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zahidnotes_app/models/wp_models.dart';
import 'package:zahidnotes_app/screens/post_detail_screen.dart';
import 'package:zahidnotes_app/services/pdf_links_service.dart';

/// Regression tests for the PDF Links card (v1.0.3).
///
/// The old card used a bare `href="..."` regex: no labels, one href per
/// row (so a subject's View + Download became two rows) and a hard
/// `.take(5)` cap. These tests run the new extractor against REAL
/// `content.rendered` HTML fetched live from zahidnotes.com on
/// 2026-11-30 (saved under test/fixtures/) — all four Smart Syllabus
/// posts (incl. both placeholders), one MCQ post, one Test Papers
/// post, one Notes post (zero PDFs), one Guess Papers post (zero
/// PDFs) and one Pairing Scheme post (single Download button + preview
/// iframe). Expected labels / file ids are the verified mappings in
/// ~/workspace/smart-syllabus-link-map.md.
void main() {
  String fixture(String name) =>
      File('test/fixtures/$name').readAsStringSync();

  group('Smart Syllabus extractor (real live HTML)', () {
    test('1st Year (19421): 8 labeled rows, all live', () {
      final rows = extractPdfRows(fixture('syllabus_1st_year_19421.html'));
      expect(rows.length, 8);
      expect(rows.map((r) => r.source).toSet(), {'syllabus'});
      expect(rows.every((r) => r.available), isTrue);
      expect(rows.first.label, 'English 1st Year (Smart Syllabus) ALP 2027');
      expect(rows.first.fileId, '1Vpv8_PWGtkutYAIojM98jLV4xNAozXzN');
      expect(rows.last.label, 'Islamic Study 1st Year (Smart Syllabus) ALP 2027');
      expect(rows.last.fileId, '1fqrOrayxCSQ8LCkn-EzEQ2mnBHQItsX0');
      // View + Download share one file id per subject — no duplicate rows.
      expect(rows.map((r) => r.fileId).toSet().length, 8);
      // The 5-item <ul> trap must not leak in as labels.
      expect(rows.any((r) => r.label.contains('Reduced Topics')), isFalse);
    });

    test('9th Class (19416): 8 rows, Computer kept as disabled', () {
      final rows = extractPdfRows(fixture('syllabus_9th_19416.html'));
      expect(rows.length, 8);
      expect(rows.where((r) => r.available).length, 7);
      final computer = rows[6];
      expect(computer.label, 'Computer 9th Class (Smart Syllabus) ALP 2027');
      expect(computer.available, isFalse);
      expect(computer.fileId, isNull);
      expect(rows[0].fileId, '1Z-Gsv5tGJ_AxEUH1FEAru7erqGdFUCHO');
      expect(rows[7].fileId, '1cXJ8cXLZX8h6190yktIdGVmwlFnr8ZPA');
    });

    test('10th Class (19420): 10 rows, Islamic Study kept as disabled', () {
      final rows = extractPdfRows(fixture('syllabus_10th_19420.html'));
      expect(rows.length, 10);
      expect(rows.where((r) => r.available).length, 9);
      final islamic = rows[7];
      expect(islamic.label, 'Islamic Study 10th Class (Smart Syllabus) ALP 2027');
      expect(islamic.available, isFalse);
      expect(islamic.fileId, isNull);
      expect(rows[8].label, 'General Science 10th Class (Smart Syllabus) ALP 2027');
      expect(rows[9].fileId, '1jekl3-9zwO_nUaRyMQanfIJMqC6GL12L');
    });

    test('2nd Year (19422): 8 labeled rows, all live', () {
      final rows = extractPdfRows(fixture('syllabus_2nd_year_19422.html'));
      expect(rows.length, 8);
      expect(rows.every((r) => r.available), isTrue);
      expect(rows.first.fileId, '1w9QgZ81yp-XjixhBJAnDmO3skkaYf1mE');
      expect(rows.last.label, 'Pak Study 2nd Year (Smart Syllabus) ALP 2027');
      expect(rows.last.fileId, '1jyietmndMOF2YC53qBnlLn92DqtPgQuz');
    });

    test('canonical View/Download URLs are rebuilt from the file id', () {
      final rows = extractPdfRows(fixture('syllabus_1st_year_19421.html'));
      expect(
        rows.first.previewUrl,
        'https://drive.google.com/file/d/1Vpv8_PWGtkutYAIojM98jLV4xNAozXzN/preview',
      );
      expect(
        rows.first.downloadUrl,
        'https://drive.google.com/uc?export=download&id=1Vpv8_PWGtkutYAIojM98jLV4xNAozXzN',
      );
      expect(rows.first.downloadUrl, isNot(contains('&#038;')));
      expect(rows.first.downloadUrl, isNot(contains('&amp;')));
    });
  });

  group('Other post types (real live HTML)', () {
    test('MCQ post (15820): 6 chapter rows with CHAPTER labels', () {
      final rows = extractPdfRows(fixture('mcq_poultry_15820.html'));
      expect(rows.length, 6);
      expect(rows.map((r) => r.source).toSet(), {'mcq'});
      expect(rows.every((r) => r.available), isTrue);
      expect(rows[0].label, startsWith('CHAPTER 1'));
      expect(rows[0].fileId, '1n-LCaGYu7tx5K4kGyoOrnHU0IFl31LFZ');
      expect(rows[5].label, startsWith('CHAPTER 6'));
      expect(rows[5].fileId, '11ejDBT5MXDS2HcLMapYWEJPxMJNJhD4G');
    });

    test('Test Papers post (13297): 4 rows, View recovered from onclick', () {
      final rows = extractPdfRows(fixture('test_papers_punjabi_13297.html'));
      expect(rows.length, 4);
      expect(rows.map((r) => r.source).toSet(), {'test'});
      expect(rows.every((r) => r.available), isTrue);
      expect(rows[0].label, 'پنجابی ٹیسٹ حصہ نثر(ٹیسٹ نمبر1)');
      expect(rows[0].fileId, '1BDdfR-dTxtJXZFQupZmtuSbvgnY7PDAm');
      expect(rows[3].fileId, '1MKy7facKi25hnvFup0rGhksYhEXeoKb6');
    });

    test('Notes post (15819): zero Drive PDFs — card must hide', () {
      expect(extractPdfRows(fixture('notes_poultry_15819.html')), isEmpty);
    });

    test('Guess Papers post (15867): generic article, zero Drive PDFs', () {
      expect(extractPdfRows(fixture('guess_poultry_15867.html')), isEmpty);
    });

    test('Pairing Scheme post (26947): 1 generic row from Download button', () {
      final rows = extractPdfRows(fixture('pairing_masihi_26947.html'));
      expect(rows.length, 1);
      expect(rows.first.source, 'generic');
      expect(rows.first.fileId, '1zBs8qFR8K3k5NyK8Uwqnubpbz-3S3vS6');
      // Label is the post's own "Download … PDF" heading — not the
      // iframe's position (the iframe comes before the heading) and
      // not a bare "PDF".
      expect(
        rows.first.label,
        'Download 1st Year Masihi Taleem Pairing Scheme 2027 PDF',
      );
    });
  });

  group('Placeholders in inline HTML', () {
    test('href="#" row is kept labeled but disabled', () {
      const html = '''
<div style="display:flex;align-items:center;gap:10px;">
<span style="flex:1;font-weight:600;">Islamic Study 10th Class (Smart Syllabus) ALP 2027</span>
<a href="#" style="background:#1e88e5;">View</a>
<a href="#" style="background:#43a047;">Download</a></div>''';
      final rows = extractPdfRows(html);
      expect(rows.length, 1);
      expect(rows.first.label, contains('Islamic Study'));
      expect(rows.first.available, isFalse);
    });

    test('unrelated flex divs without a flex:1 label span are ignored', () {
      const html = '''
<div style="display:flex;"><span>Just a box</span></div>
<p>No PDFs here.</p>''';
      expect(extractPdfRows(html), isEmpty);
    });
  });

  group('Syllabus section suppression in the body', () {
    test('removes the download section from all four syllabus posts', () {
      for (final name in [
        'syllabus_1st_year_19421.html',
        'syllabus_9th_19416.html',
        'syllabus_10th_19420.html',
        'syllabus_2nd_year_19422.html',
      ]) {
        final html = fixture(name);
        final stripped = stripSyllabusDownloadSection(html);
        expect(stripped, isNot(contains('Download Smart Syllabus 2027 PDF')));
        expect(stripped, isNot(contains('drive.google.com')));
        // The separate 5-item subject list and the rest stay.
        expect(stripped, contains('wp-block-list'));
        expect(stripped.length, lessThan(html.length));
      }
    });

    test('leaves MCQ / Test Papers / Notes / Guess / Pairing untouched', () {
      for (final name in [
        'mcq_poultry_15820.html',
        'test_papers_punjabi_13297.html',
        'notes_poultry_15819.html',
        'guess_poultry_15867.html',
        'pairing_masihi_26947.html',
      ]) {
        final html = fixture(name);
        expect(stripSyllabusDownloadSection(html), html);
      }
    });
  });

  group('Card rendering (widget)', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    WpPost postWith(String content, {String title = 'Test Post'}) {
      return WpPost(
        id: 1,
        date: '2026-11-30T00:00:00',
        slug: 'test-post',
        link: 'https://zahidnotes.com/test-post/',
        title: title,
        excerpt: '',
        content: content,
        categories: const [],
      );
    }

    Future<void> pumpPost(WidgetTester tester, WpPost post) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: PostDetailScreen(post: post)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('syllabus post shows labeled rows, body section not duplicated',
        (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('syllabus_1st_year_19421.html'),
          title: '1st Year Smart Syllabus 2027',
        ),
      );
      // Card header + one label per subject (the body copy of the
      // section is stripped, so each label appears exactly once).
      expect(find.text('PDF Links'), findsOneWidget);
      expect(
        find.text('English 1st Year (Smart Syllabus) ALP 2027'),
        findsOneWidget,
      );
      expect(
        find.text('Islamic Study 1st Year (Smart Syllabus) ALP 2027'),
        findsOneWidget,
      );
    });

    testWidgets('9th syllabus placeholder row renders labeled + Coming Soon',
        (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('syllabus_9th_19416.html'),
          title: '9th Class Smart Syllabus 2027',
        ),
      );
      expect(
        find.text('Computer 9th Class (Smart Syllabus) ALP 2027'),
        findsOneWidget,
      );
      expect(find.text('Coming Soon'), findsOneWidget);
    });

    testWidgets('Notes post shows no PDF card at all', (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('notes_poultry_15819.html'),
          title: '9th Class Poultry Farming Notes',
        ),
      );
      expect(find.text('PDF Links'), findsNothing);
    });
  });
}
