import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/skeleton_widgets.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/common_widgets.dart';
import '../widgets/post_list_view.dart';
import '../widgets/post_tile.dart';
import 'post_detail_screen.dart';
import 'quiz_webview_screen.dart';

/// Online Tests flow: Class → Subject → Chapter → Topic → Quiz.
///
/// Works for EVERY subject, not just a hardcoded few: the subject's
/// chapter-list category is resolved live from its main post (see
/// [ApiService.fetchChapterCategoryIdForSubject]). A subject with no
/// chapter tests yet falls back to its main post.
///
/// The quiz itself is a Quiz Maker web quiz — it only runs with
/// JavaScript, so a topic always opens in a WebView
/// ([QuizWebViewScreen]). Rendering a topic post as static HTML can
/// never start the test; that was why online tests "didn't work".
class OnlineTestsScreen extends StatelessWidget {
  final ClassInfo classInfo;

  const OnlineTestsScreen({super.key, required this.classInfo});

  @override
  Widget build(BuildContext context) {
    final api = ApiService();
    return Scaffold(
      appBar: AppBar(title: Text('${classInfo.name} Online Tests')),
      body: Column(
        children: [
          Expanded(
            child: PostListView(section: SectionType.onlineTests,
              load: () => api.fetchPosts(
                categoryId: classInfo.onlineTestCategoryId,
              ),
              onTap: (post) =>
                  openSubjectTests(context, classInfo, post),
              emptyMessage: 'No online tests found for this class yet.',
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}

/// Open a subject's tests: resolve its chapter list and show the
/// chapter screen; if the subject has no chapter tests, show its
/// main post instead. Shared by the Online Tests screen and the
/// subject screen's Online Tests tab.
Future<void> openSubjectTests(
  BuildContext context,
  ClassInfo classInfo,
  WpPost subjectPost,
) async {
  final api = ApiService();
  int? chapterCategoryId;
  try {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primaryRed),
              SizedBox(width: 16),
              Text('Loading…', style: TextStyle(fontSize: 15)),
            ],
          ),
        ),
      ),
    );
    chapterCategoryId =
        await api.fetchChapterCategoryIdForSubject(subjectPost);
  } catch (_) {
    chapterCategoryId = null;
  } finally {
    if (context.mounted) Navigator.of(context).pop();
    api.dispose();
  }
  if (!context.mounted) return;
  if (chapterCategoryId != null) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChapterListScreen(
          classInfo: classInfo,
          subjectPost: subjectPost,
          parentCategoryId: chapterCategoryId!,
        ),
      ),
    );
  } else {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(post: subjectPost)),
    );
  }
}

/// Chapter list — all chapters of a subject.
class ChapterListScreen extends StatefulWidget {
  final ClassInfo classInfo;
  final WpPost subjectPost;
  final int parentCategoryId;

  const ChapterListScreen({
    super.key,
    required this.classInfo,
    required this.subjectPost,
    required this.parentCategoryId,
  });

  @override
  State<ChapterListScreen> createState() => _ChapterListScreenState();
}

class _ChapterListScreenState extends State<ChapterListScreen> {
  final ApiService _api = ApiService();
  late Future<List<WpCategory>> _chaptersFuture;
  late Future<List<WpPost>> _chapterPostsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _chaptersFuture = _api.fetchChapters(widget.parentCategoryId);
    _chapterPostsFuture = _api.fetchChapterPosts(widget.parentCategoryId);
  }

  void _retry() {
    setState(_load);
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  int _chapterNumber(String name) {
    final m = RegExp(r'chapter\s*(\d+)', caseSensitive: false).firstMatch(name);
    return m == null ? 0 : int.tryParse(m.group(1)!) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectPost.title)),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<WpCategory>>(
              future: _chaptersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SkeletonList(itemCount: 8);
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message:
                        'Chapters could not load. Please check your internet and try again.',
                    onRetry: _retry,
                  );
                }
                final chapters = snapshot.data ?? [];
                if (chapters.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.quiz_outlined,
                    title: 'No chapters found',
                    subtitle: 'No chapters found for this subject.',
                  );
                }
                chapters.sort(
                  (a, b) => _chapterNumber(a.name).compareTo(
                        _chapterNumber(b.name),
                      ),
                );
                return FutureBuilder<List<WpPost>>(
                  future: _chapterPostsFuture,
                  builder: (context, postSnap) {
                    final chapterPosts = postSnap.data ?? [];
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: chapters.length,
                      itemBuilder: (context, i) {
                        final ch = chapters[i];
                        final num = _chapterNumber(ch.name);
                        final chapterPost = chapterPosts
                            .where(
                              (p) => _chapterNumber(p.title) == num,
                            )
                            .firstOrNull;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GradientButton(
                            label:
                                '${ch.name}  •  ${ch.count} Topics',
                            icon: Icons.quiz_outlined,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TopicListScreen(
                                    chapter: ch,
                                    chapterPost: chapterPost,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}

/// Topic list — all topics of a chapter (each topic is one quiz).
class TopicListScreen extends StatefulWidget {
  final WpCategory chapter;
  final WpPost? chapterPost;

  const TopicListScreen({
    super.key,
    required this.chapter,
    this.chapterPost,
  });

  @override
  State<TopicListScreen> createState() => _TopicListScreenState();
}

class _TopicListScreenState extends State<TopicListScreen> {
  final ApiService _api = ApiService();
  late Future<List<WpPost>> _topicsFuture;

  @override
  void initState() {
    super.initState();
    _topicsFuture = _api.fetchChapterTopics(widget.chapter.id);
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _topicsFuture = _api.fetchChapterTopics(widget.chapter.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.chapter.name)),
      body: Column(
        children: [
          if (widget.chapterPost != null &&
              widget.chapterPost!.excerpt.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                widget.chapterPost!.excerpt,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<WpPost>>(
              future: _topicsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SkeletonList(itemCount: 8);
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message:
                        'Topics could not load. Please check your internet and try again.',
                    onRetry: _retry,
                  );
                }
                final topics = snapshot.data ?? [];
                if (topics.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.play_circle_outline,
                    title: 'No topics found',
                    subtitle: 'No topics found for this chapter.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: topics.length,
                  itemBuilder: (context, i) {
                    final topic = topics[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GradientButton(
                        label: topic.title,
                        icon: Icons.play_circle_outline,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuizWebViewScreen(
                                url: topic.link,
                                title: topic.title,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}
