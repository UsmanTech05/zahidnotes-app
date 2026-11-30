import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zahidnotes_app/models/wp_models.dart';
import 'package:zahidnotes_app/screens/post_detail_screen.dart';
import 'package:zahidnotes_app/services/api_service.dart';

/// Regression test for Bug 2: post content rendering one character per
/// line (near-zero width) on the Post screen.
///
/// The live "9th Class English Online Tests" post (id 16042) ends with an
/// "elegant interlink" section whose boxes use `display: flex` — which
/// flutter_html 3.0.0 does NOT support. The failing case is dumped
/// paragraph by paragraph so the collapsed width is visible in logs.
void main() {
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

  /// Logs every rendered paragraph: its width and how many visual lines
  /// the text wrapped into. A healthy paragraph is ~screen width with a
  /// few lines; a collapsed one is ~1 char wide with one line per char.
  void dumpParagraphs(WidgetTester tester) {
    final richTexts = find.byType(RichText);
    // ignore: avoid_print
    print('--- RichText count: ${richTexts.evaluate().length} ---');
    for (final e in richTexts.evaluate()) {
      final render = e.renderObject as RenderParagraph;
      // NOTE: do not re-layout this span tree with a fresh TextPainter —
      // it contains WidgetSpans (block elements) whose placeholder
      // dimensions only exist inside the real paragraph layout.
      // Width + height alone show a collapse: a collapsed paragraph is
      // ~1 char wide and very tall.
      final text = render.text.toPlainText().replaceAll('\n', ' | ');
      final preview =
          text.length > 90 ? '${text.substring(0, 90)}…' : text;
      // ignore: avoid_print
      print(
        'para w=${render.size.width.toStringAsFixed(1)} '
        'h=${render.size.height.toStringAsFixed(1)} text="$preview"',
      );
    }
    final htmlSize = tester.getSize(find.byType(Html));
    // ignore: avoid_print
    print('Html widget size: $htmlSize');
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

  testWidgets('plain paragraphs render at full width', (tester) async {
    await pumpPost(
      tester,
      postWith(
        '<p>9th Class English Online Tests are available here for Punjab Board students who want to improve their English preparation through regular MCQ practice.</p>'
        '<h2>Why Are 9th Class English Online Tests Important?</h2>'
        '<p>Biology is an important science subject that requires a clear understanding of biological concepts.</p>',
        title: '9th Class English Online Tests',
      ),
    );
    dumpParagraphs(tester);
    final htmlSize = tester.getSize(find.byType(Html));
    expect(htmlSize.width, closeTo(358, 1.0));
  });

  testWidgets('live post 16042 (with flex interlink boxes) renders full width',
      (tester) async {
    final content =
        File('test/fixtures/post_16042_content.html').readAsStringSync();
    await pumpPost(
      tester,
      postWith(content, title: '9th Class English Online Tests'),
    );
    dumpParagraphs(tester);
    final htmlSize = tester.getSize(find.byType(Html));
    expect(htmlSize.width, closeTo(358, 1.0));
    // The "Must Read:" line must be a short wrapped line, not one
    // character per line.
    final mustRead = find.byWidgetPredicate(
      (w) =>
          w is RichText &&
          w.text.toPlainText().contains('Must Read:'),
    );
    expect(mustRead, findsWidgets);
    for (final e in mustRead.evaluate()) {
      final render = e.renderObject as RenderParagraph;
      // ignore: avoid_print
      print(
        'Must Read para w=${render.size.width} h=${render.size.height}',
      );
      expect(render.size.width, greaterThan(200));
      // One character per line would make this ~25 lines tall
      // (16px font * 1.55 line height ≈ 25px per line).
      expect(render.size.height, lessThan(150));
    }
  });

  testWidgets('flex interlink box alone renders full width', (tester) async {
    await pumpPost(
      tester,
      postWith(
        '<div style="clear: both; display: block; width: 100%; margin-top: 30px; overflow: hidden;">'
        '<style>.zn-elegant-box { display: flex; align-items: center; }</style>'
        '<div class="zn-elegant-box">'
        '<span>✅</span><br />'
        '<strong>Must Read:</strong><br />'
        '<a href="https://zahidnotes.com/9th-class-english-mcqs/">9th Class English MCQs</a>'
        '</div></div>',
        title: '9th Class English Online Tests',
      ),
    );
    dumpParagraphs(tester);
    final htmlSize = tester.getSize(find.byType(Html));
    expect(htmlSize.width, closeTo(358, 1.0));
  });

  testWidgets('quiz topic shows the Start Online Test card in the reader',
      (tester) async {
    // Real rendered fragment of a quiz topic post (9th Physics Ch 01,
    // id 23822): Quiz Maker renders the quiz inside a div whose class
    // contains "ays_quiz".
    await pumpPost(
      tester,
      postWith(
        '<p class="wp-block-paragraph"><div class=\'ays-quiz-wrap\'>'
        '<div class=\'ays-quiz-container ays_quiz_classic_light\''
        ' id=\'ays-quiz-container-1550\'>quiz</div></div></p>',
        title: '9TH PHYSICS CH 01 ONLINE TEST',
      ),
    );
    expect(find.text('Start Online Test'), findsOneWidget);
    expect(find.text('Online Test — Ready'), findsOneWidget);
  });

  test('postHasQuiz detects real quiz topics, not plain posts', () {
    // Live 9th Physics topic post 23822 contains the rendered quiz.
    final quizTopic = postWith(
      '<div class=\'ays-quiz-container ays_quiz_classic_light\'>quiz</div>',
    );
    expect(postHasQuiz(quizTopic), isTrue);

    // Live online-test main post 16042 has no quiz — it is a plain
    // article with chapter links, so it belongs on the Post screen.
    final mainPost = postWith(
      File('test/fixtures/post_16042_content.html').readAsStringSync(),
    );
    expect(postHasQuiz(mainPost), isFalse);

    // The sanitizer must not change quiz detection (it only rewrites
    // display declarations).
    expect(
      postHasQuiz(
        postWith(sanitizeHtmlForRender(quizTopic.content)),
      ),
      isTrue,
    );
  });

  test('sanitizeHtmlForRender rewrites only flex/grid display values', () {
    const input =
        '<style>.a{display:flex}.b{display:inline-flex}.c{display:grid}'
        '.d{display:inline-grid}.e{display:block;color:red}</style>'
        '<div style="display: flex">x</div>';
    final out = sanitizeHtmlForRender(input);
    expect(out, contains('display:block'));
    expect(out, contains('display:inline-block'));
    expect(out, isNot(contains('display:flex')));
    expect(out, isNot(contains('display:grid')));
    expect(out, isNot(contains('inline-flex')));
    expect(out, isNot(contains('inline-grid')));
    expect(out, contains('color:red'));
  });

  test('sanitizeHtmlForRender drops percentage width/height, keeps the rest',
      () {
    const input =
        '<div style="display: block; width: 100%; height: 50%; max-width: 100%; min-width: 50%; border-width: 2px; color: red;">x</div>';
    final out = sanitizeHtmlForRender(input);
    expect(out, contains('width:auto'));
    expect(out, contains('height:auto'));
    // max-/min-/border-width are untouched (flutter_html ignores the
    // first two and parses the third correctly).
    expect(out, contains('max-width: 100%'));
    expect(out, contains('min-width: 50%'));
    expect(out, contains('border-width: 2px'));
    expect(out, contains('color: red'));
    // The bare `width:` / `height:` declarations are gone (the
    // `max-width: 100%` substring is expected to stay — it is kept).
    expect(out, isNot(contains('; width: 100%')));
    expect(out, isNot(contains('; height: 50%')));
  });

  testWidgets('percentage-width wrapper div renders full width',
      (tester) async {
    await pumpPost(
      tester,
      postWith(
        '<div style="clear: both; display: block; width: 100%; margin-top: 30px; overflow: hidden;">'
        '<p>Some long body text that should wrap across the full width of the screen like a normal paragraph does on the website.</p>'
        '</div>',
        title: '9th Class English Online Tests',
      ),
    );
    dumpParagraphs(tester);
    final htmlSize = tester.getSize(find.byType(Html));
    expect(htmlSize.width, closeTo(358, 1.0));
    final body = find.byWidgetPredicate(
      (w) =>
          w is RichText &&
          w.text.toPlainText().contains('Some long body text'),
    );
    expect(body, findsOneWidget);
    final render = body.evaluate().single.renderObject as RenderParagraph;
    expect(render.size.width, greaterThan(200));
    expect(render.size.height, lessThan(200));
  });
}
