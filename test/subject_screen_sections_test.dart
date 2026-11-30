import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zahidnotes_app/models/wp_models.dart';
import 'package:zahidnotes_app/screens/subject_screen.dart';
import 'package:zahidnotes_app/services/api_service.dart';
import 'package:zahidnotes_app/services/app_config.dart';

/// Regression test for Bug 2: the subject screen showed its sections
/// as a top TabBar (Notes / Test Papers / Online Tests / MCQs / ...)
/// that overflowed and cut section names off at the right edge.
///
/// Sections are now prominent buttons in the body, below the subject
/// header. Tapping a button shows that section's list underneath.
///
/// The test drives the screen with a mock API client, so no network
/// is needed. (There is no Flutter SDK in this VM — run with
/// `flutter test`; CI runs it on every push.)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // BannerAdWidget creates a real BannerAd and calls load(); in a
    // widget test there is no AdMob platform side, so answer the
    // channel calls with null instead of throwing MissingPluginException.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/google_mobile_ads'),
      (MethodCall call) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/google_mobile_ads'),
      null,
    );
  });

  Map<String, dynamic> postJson({
    required int id,
    required String slug,
    required String title,
    String content = '',
    int categoryId = 0,
  }) {
    return {
      'id': id,
      'date': '2026-11-30T00:00:00',
      'slug': slug,
      'link': 'https://zahidnotes.com/$slug/',
      'title': {'rendered': title},
      'excerpt': {'rendered': ''},
      'content': {'rendered': content},
      'categories': [categoryId],
    };
  }

  http.Response ok(List<Map<String, dynamic>> posts) {
    return http.Response(jsonEncode(posts), 200);
  }

  /// One post per section, titled like the live site, so the
  /// subject-name filter keeps them (all contain "Computer Science").
  Future<http.Response> handle(http.Request request) async {
    final params = request.url.queryParameters;
    final slug = params['slug'];
    if (slug != null) {
      return ok([
        postJson(
          id: 900,
          slug: slug,
          title: '9th Class Smart Syllabus 2027',
          content: '<p>Smart Syllabus 2027 content for 9th Class.</p>',
        ),
      ]);
    }
    const titles = {
      '1234': '9th Class Computer Science Notes',
      '1160': '9th Class Computer Science Test Papers',
      '1180': '9th Class Computer Science Online Tests',
      '1175': '9th Class Computer Science MCQs',
      '1170': '9th Class Computer Science Pairing Scheme',
      '1165': '9th Class Computer Science Guess Papers',
    };
    final category = params['categories'];
    final title = titles[category];
    if (title == null) return ok([]);
    final id = int.parse(category!);
    return ok([
      postJson(
        id: id,
        slug: 'test-$category',
        title: title,
        categoryId: id,
      ),
    ]);
  }

  const subject = WpCategory(
    id: 1234,
    count: 1,
    name: 'Computer Science',
    slug: 'computer-science',
    parent: 0,
    link: 'https://zahidnotes.com/computer-science/',
  );

  Future<void> pumpSubject(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SubjectScreen(
          classInfo: classes[0],
          subject: subject,
          api: ApiService(client: MockClient(handle)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('all seven sections are buttons, no TabBar',
      (tester) async {
    await pumpSubject(tester);

    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(TabBarView), findsNothing);
    expect(find.text('Choose a Section'), findsOneWidget);
    for (final label in [
      'Notes',
      'Test Papers',
      'Online Tests',
      'MCQs',
      'Pairing Scheme',
      'Guess Papers',
      'Smart Syllabus',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // The Notes list (default section) is shown underneath.
    expect(
      find.text('9th Class Computer Science Notes'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a section button switches the list', (tester) async {
    await pumpSubject(tester);

    await tester.tap(find.text('MCQs'));
    await tester.pumpAndSettle();

    expect(
      find.text('9th Class Computer Science MCQs'),
      findsOneWidget,
    );
    // The Notes list is gone — the button really switched sections.
    expect(
      find.text('9th Class Computer Science Notes'),
      findsNothing,
    );

    await tester.tap(find.text('Guess Papers'));
    await tester.pumpAndSettle();
    expect(
      find.text('9th Class Computer Science Guess Papers'),
      findsOneWidget,
    );
  });

  testWidgets('Online Tests section shows the View Chapter-wise Tests button',
      (tester) async {
    await pumpSubject(tester);

    await tester.tap(find.text('Online Tests'));
    await tester.pumpAndSettle();

    expect(find.text('View Chapter-wise Tests'), findsOneWidget);
    expect(
      find.text('9th Class Computer Science Online Tests'),
      findsOneWidget,
    );
  });

  testWidgets('Smart Syllabus button shows the syllabus post',
      (tester) async {
    await pumpSubject(tester);

    await tester.tap(find.text('Smart Syllabus'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Smart Syllabus 2027 content for 9th Class'),
      findsOneWidget,
    );
  });
}
