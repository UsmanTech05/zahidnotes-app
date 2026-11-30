import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
// Parser-level reproduction of Bug 1 needs the same entry point the
// reader hits (see preflightHtmlForRender in post_detail_screen.dart).
// ignore: implementation_imports
import 'package:flutter_html/src/css_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zahidnotes_app/models/wp_models.dart';
import 'package:zahidnotes_app/screens/post_detail_screen.dart';

/// Regression test for Bug 1: a Pairing Scheme post's body rendered the
/// Flutter red error screen instead of content —
/// `LateInitializationError: Field '_currentProperty' has not been
/// initialized`.
///
/// Root cause (verified against flutter_html 3.0.0 + csslib 1.0.2): the
/// post's only `<style>` block is a lone `@media` rule for the Drive PDF
/// preview iframe. csslib's visitor walks an `@media` rule's media query
/// (`max-width:767px`) BEFORE its inner rules, and flutter_html's
/// `DeclarationVisitor.visitExpressions` reads a `late` field that is
/// only set when a plain declaration is visited — so with no declaration
/// visited yet, parsing the `<style>` block throws while [Html] builds.
///
/// Fixtures are the REAL live `content.rendered` of the posts, fetched
/// from the WP REST API 2026-11-30 (direct curl to zahidnotes.com was
/// blocked from this VM, so they were fetched via the jina.ai reader
/// proxy and verified byte-identical against the API JSON):
/// * `pairing_general_science_tech_26690.html` — the reported post,
///   "9th Class General Science Tech Pairing Scheme 2027" (id 26690).
///   Its style block is
///   `@media (max-width:767px){.elementor-widget-html
///   iframe{width:100%!important;height:480px!important;}}`.
/// * `pairing_general_science_tech_26900.html` — the 10th Class sibling
///   (id 26900), same crash with the Gutenberg variant of the snippet:
///   `@media(max-width:767px){.wp-block-html
///   iframe{width:100%!important;height:360px!important;}}`.
///   The 10th Computer Science Tech post (id 26891) and the 1st Year
///   Masihi post (fixture `pairing_masihi_26947.html`) carry the
///   identical `.wp-block-html` snippet and crashed the same way; the
///   Masihi fixture is covered below too.
///
/// NOTE: no Dart/Flutter SDK exists in this VM, so these tests were
/// written carefully but NOT run locally — CI runs `flutter test`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  String fixture(String name) =>
      File('test/fixtures/$name').readAsStringSync();

  String styleBlockOf(String html) {
    final match = RegExp(
      r'<style[^>]*>(.*?)</style>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    return match?.group(1) ?? '';
  }

  WpPost postWith(String content, {int id = 1, String title = 'Test Post'}) {
    return WpPost(
      id: id,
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

  group('Bug 1 reproduction (parser level)', () {
    // NOTE: the thrown error's runtime type prints as
    // LateInitializationError, but that name is not usable as a type
    // in this SDK, so the tests below assert on the runtime type
    // name instead of `isA<LateInitializationError>()`.
    test('live 26690 <style> block crashes flutter_html CSS parsing', () {
      final css =
          styleBlockOf(fixture('pairing_general_science_tech_26690.html'));
      expect(css, contains('@media (max-width:767px)'));
      expect(
        () => parseExternalCss(css, null),
        throwsA(
          predicate(
            (e) =>
                e is Error &&
                e.runtimeType.toString().contains('LateInitialization'),
          ),
        ),
      );
    });

    test('live 26900 sibling <style> block crashes the same way', () {
      final css =
          styleBlockOf(fixture('pairing_general_science_tech_26900.html'));
      expect(css, contains('@media(max-width:767px)'));
      expect(
        () => parseExternalCss(css, null),
        throwsA(
          predicate(
            (e) =>
                e is Error &&
                e.runtimeType.toString().contains('LateInitialization'),
          ),
        ),
      );
    });

    test('Masihi pairing fixture (26947) carries the same lone @media',
        () {
      final css = styleBlockOf(fixture('pairing_masihi_26947.html'));
      expect(css, contains('@media(max-width:767px)'));
      expect(
        () => parseExternalCss(css, null),
        throwsA(
          predicate(
            (e) =>
                e is Error &&
                e.runtimeType.toString().contains('LateInitialization'),
          ),
        ),
      );
    });

    test('@media AFTER plain rules does not crash (order matters)', () {
      // Test Papers 13297 has @media at the end of its <style> block,
      // after many plain declarations — the first declaration already
      // set _currentProperty, so the media query is visited safely.
      // This is why only some posts red-screened.
      final css = styleBlockOf(fixture('test_papers_punjabi_13297.html'));
      expect(css, contains('@media (max-width: 480px)'));
      expect(() => parseExternalCss(css, null), returnsNormally);
    });
  });

  group('sanitizeHtmlForRender strips the crashing at-rules', () {
    test('26690: @media gone, tables/text/iframe kept', () {
      final raw = fixture('pairing_general_science_tech_26690.html');
      final out = sanitizeHtmlForRender(raw);
      expect(out, isNot(contains('@media')));
      expect(out, isNot(contains('max-width:767px')));
      expect(out, contains('Paper Pattern 2027'));
      expect(out, contains('How to Prepare'));
      expect(out, contains('<table'));
      expect(out, contains('<iframe'));
      expect(out, contains('1z8jv7TZV1oJ8r-eDSPMPL0p1r3HVaOCD'));
      // The sanitized CSS now parses cleanly.
      expect(
        () => parseExternalCss(styleBlockOf(out), null),
        returnsNormally,
      );
    });

    test('26900 sibling: @media gone, body kept', () {
      final out = sanitizeHtmlForRender(
        fixture('pairing_general_science_tech_26900.html'),
      );
      expect(out, isNot(contains('@media')));
      expect(out, contains('<table'));
      expect(out, contains('<iframe'));
    });

    test('plain rule sets are kept verbatim (no regression)', () {
      // 16042 interlink-box colours and 13297 pdf-row styling must
      // survive — only the at-rules go.
      final interlink = sanitizeHtmlForRender(
        fixture('post_16042_content.html'),
      );
      expect(interlink, contains('.zn-elegant-box'));
      expect(interlink, contains('background-color: #f8f9fa'));
      expect(interlink, contains('color: #0d6efd'));

      final papers = sanitizeHtmlForRender(
        fixture('test_papers_punjabi_13297.html'),
      );
      expect(papers, contains('.pdf-container'));
      expect(papers, contains('.pdf-row'));
      expect(papers, isNot(contains('@media')));
    });

    test('other at-rules are stripped too (@keyframes, @import)', () {
      const input =
          '<style>@import url("x.css"); .a{color:red} @keyframes spin{from{opacity:0}to{opacity:1}} .b{color:blue} @supports (display:grid){.c{display:grid}}</style>'
          '<p>hi</p>';
      final out = sanitizeHtmlForRender(input);
      expect(out, isNot(contains('@import')));
      expect(out, isNot(contains('@keyframes')));
      expect(out, isNot(contains('@supports')));
      expect(out, contains('.a{color:red}'));
      expect(out, contains('.b{color:blue}'));
      expect(out, contains('<p>hi</p>'));
    });

    test('an @ inside a comment or string is not a rule', () {
      const input =
          '<style>.a{content:"@media"} /* @media (max-width:1px){} */ .b{color:red}</style>';
      final out = sanitizeHtmlForRender(input);
      expect(out, contains('content:"@media"'));
      expect(out, contains('/* @media (max-width:1px){} */'));
      expect(out, contains('.b{color:red}'));
    });
  });

  group('preflightHtmlForRender safety net', () {
    test('sanitized 26690 passes through unchanged', () {
      final clean = sanitizeHtmlForRender(
        fixture('pairing_general_science_tech_26690.html'),
      );
      expect(preflightHtmlForRender(clean), clean);
    });

    test('RAW 26690 is degraded, not passed through (net catches it)', () {
      // Even if sanitize were bypassed, the pre-flight must not hand
      // crashing CSS to Html: it drops the <style> block instead.
      final raw = fixture('pairing_general_science_tech_26690.html');
      final checked = preflightHtmlForRender(raw);
      expect(checked, isNotNull);
      expect(checked, isNot(contains('<style')));
      expect(checked, contains('Paper Pattern 2027'));
      expect(checked, contains('<table'));
    });

    test('plain-rule posts pass through unchanged', () {
      final clean = sanitizeHtmlForRender(
        fixture('post_16042_content.html'),
      );
      expect(preflightHtmlForRender(clean), clean);
    });

    test('plainTextFromHtml strips tags and decodes entities', () {
      expect(
        plainTextFromHtml('<p>Hello &amp; <strong>world</strong></p>'),
        'Hello & world',
      );
      expect(
        plainTextFromHtml('<h2>Q.1 &#8212; MCQs</h2><p>a&nbsp;b</p>'),
        'Q.1 — MCQs a b',
      );
    });
  });

  group('reader renders the crashing posts (widget)', () {
    testWidgets('live 26690 post renders body + PDF Links, no error screen',
        (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('pairing_general_science_tech_26690.html'),
          id: 26690,
          title: '9th Class General Science Tech Pairing Scheme 2027',
        ),
      );
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(tester.takeException(), isNull);
      // The PDF Links card above the body still works (View covers
      // the PDF preview the iframe used to show).
      expect(find.text('PDF Links'), findsOneWidget);
      // Body content is actually there, not a blank page.
      expect(find.textContaining('Paper Pattern 2027'), findsWidgets);
      expect(find.textContaining('How to Prepare'), findsWidgets);
      expect(find.textContaining('Objective Questions'), findsWidgets);
    });

    testWidgets('live 26900 sibling renders the same way', (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('pairing_general_science_tech_26900.html'),
          id: 26900,
          title: '10th Class General Science Tech Pairing Scheme 2027',
        ),
      );
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.text('PDF Links'), findsOneWidget);
      expect(find.textContaining('Paper Pattern 2027'), findsWidgets);
    });

    testWidgets('Masihi pairing post (26947) renders too', (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('pairing_masihi_26947.html'),
          id: 26947,
          title: '1st Year Masihi Taleem Pairing Scheme 2027',
        ),
      );
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.text('PDF Links'), findsOneWidget);
    });

    testWidgets('Test Papers 13297 still renders (@media-after-rules)',
        (tester) async {
      await pumpPost(
        tester,
        postWith(
          fixture('test_papers_punjabi_13297.html'),
          id: 13297,
          title: 'Test Papers Punjabi',
        ),
      );
      expect(find.byType(Html), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
