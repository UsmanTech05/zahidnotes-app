import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/common_widgets.dart';
import '../widgets/post_list_view.dart';
import '../widgets/post_tile.dart';
import 'post_detail_screen.dart';
import 'online_tests_screen.dart';

/// Subject screen — sections as prominent buttons, not tabs:
///
/// Notes | Test Papers | Online Tests | MCQs | Pairing Scheme |
/// Guess Papers | Smart Syllabus
///
/// The old top TabBar cut section names off at the right edge
/// (MCQs was half-hidden) and users did not understand tabs, so the
/// sections are now big buttons in the body, below the subject
/// header. Tapping a button shows that section's list underneath.
///
/// Notes come from the subject's own category. The other sections
/// filter the class list by subject name (the website keeps Test
/// Papers / MCQs as class-level lists). If the filter finds nothing
/// the whole class list is shown — nothing is hidden.
class SubjectScreen extends StatefulWidget {
  final ClassInfo classInfo;
  final WpCategory subject;

  /// Testability: a custom [ApiService] (e.g. with a mock client).
  /// Production callers leave this null and a live client is used.
  final ApiService? api;

  /// Whether to show the banner ad at the bottom. Production
  /// callers leave this on. Widget tests turn it off: a real
  /// BannerAd calls `load()` on the AdMob platform channel, which
  /// has no platform side in a widget test.
  final bool showAds;

  const SubjectScreen({
    super.key,
    required this.classInfo,
    required this.subject,
    this.api,
    this.showAds = true,
  });

  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  /// The seven sections, in the same order as the old tabs.
  static const List<SectionType> _sections = [
    SectionType.notes,
    SectionType.testPapers,
    SectionType.onlineTests,
    SectionType.mcqs,
    SectionType.pairingScheme,
    SectionType.guessPapers,
    SectionType.syllabus,
  ];

  late final ApiService _api = widget.api ?? ApiService();

  /// Selected section's index in [_sections] (Notes first).
  int _selectedIndex = 0;

  /// Section widgets are built lazily on first tap and then kept, so
  /// switching back to a section never refetches its list.
  final Map<int, Widget> _sectionWidgets = {};

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  Future<List<WpPost>> _filteredPosts(SectionType section) async {
    final all = await _api.fetchPosts(
      categoryId: section.categoryIdFor(widget.classInfo),
    );
    final filtered = all
        .where((p) => titleMatchesSubject(p.title, widget.subject.name))
        .toList();
    // Filter khaali ho to poori list dikhao — kuch chhupana nahi.
    return filtered.isEmpty ? all : filtered;
  }

  void _openPost(WpPost post) {
    // A post holding a Quiz Maker quiz only works in a WebView
    // (it needs JavaScript) — never as static HTML.
    openPost(context, post);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: widget.classInfo.gradient),
        ),
        title: Text(widget.subject.name),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Choose a Section',
                  trailing: widget.classInfo.name,
                ),
                const SizedBox(height: 12),
                // Section buttons — 2-column grid, so every section
                // is fully visible at once; nothing scrolls off or
                // gets cut off at the right edge.
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.9,
                  children: [
                    for (var i = 0; i < _sections.length; i++)
                      _SectionButton(
                        section: _sections[i],
                        selected: i == _selectedIndex,
                        onTap: () {
                          setState(() => _selectedIndex = i);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _sectionWidgets.putIfAbsent(
              _selectedIndex,
              () => _buildSection(_sections[_selectedIndex]),
            ),
          ),
          if (widget.showAds) const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _buildSection(SectionType section) {
    switch (section) {
      case SectionType.notes:
        // Notes — subject ki apni category
        return PostListView(
          load: () => _api.fetchPosts(
            categoryId: widget.subject.id,
          ),
          onTap: _openPost,
          emptyMessage: 'No notes found for this subject yet.',
        );
      case SectionType.testPapers:
        return PostListView(
          load: () => _filteredPosts(SectionType.testPapers),
          onTap: _openPost,
          emptyMessage: 'No test papers found.',
        );
      case SectionType.onlineTests:
        return _onlineTestsTab();
      case SectionType.mcqs:
        return PostListView(
          load: () => _filteredPosts(SectionType.mcqs),
          onTap: _openPost,
          emptyMessage: 'No MCQs found.',
        );
      case SectionType.pairingScheme:
        return PostListView(
          load: () => _filteredPosts(SectionType.pairingScheme),
          onTap: _openPost,
          emptyMessage: 'No pairing scheme found.',
        );
      case SectionType.guessPapers:
        return PostListView(
          load: () => _filteredPosts(SectionType.guessPapers),
          onTap: _openPost,
          emptyMessage: 'No guess papers found.',
        );
      case SectionType.textBooks:
        // Text Books are class-level, not per-subject, so this
        // subject screen has no Text Books section.
        return const EmptyView(message: 'No text books for this subject.');
      case SectionType.syllabus:
        return _syllabusTab();
    }
  }

  Widget _onlineTestsTab() {
    return Column(
      children: [
        FutureBuilder<List<WpPost>>(
          future: _filteredPosts(SectionType.onlineTests),
          builder: (context, snapshot) {
            final posts = snapshot.data;
            if (posts == null || posts.isEmpty) {
              return const SizedBox.shrink();
            }
            // The first post is this subject's online-test main post
            // (e.g. "9th Class Physics Online Tests"). Its chapter
            // list is resolved live for every subject — no hardcoding.
            final subjectPost = posts.first;
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: InkWell(
                onTap: () => openSubjectTests(
                  context,
                  widget.classInfo,
                  subjectPost,
                ),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.quiz_outlined, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'View Chapter-wise Tests',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Expanded(
          child: PostListView(
            load: () => _filteredPosts(SectionType.onlineTests),
            onTap: _openPost,
            emptyMessage: 'No online tests found.',
          ),
        ),
      ],
    );
  }

  Widget _syllabusTab() {
    return FutureBuilder<WpPost?>(
      future: _api.fetchSyllabusPost(widget.classInfo),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final post = snapshot.data;
        if (post == null) {
          return const Center(
            child: Text('Syllabus not found.'),
          );
        }
        return PostDetailScreen(post: post, embedded: true);
      },
    );
  }
}

/// One section button: icon chip + section name, in the app's
/// section-card style. The selected section uses the red gradient
/// (same as the site's `.zn-chapter-btn`); the rest are white cards.
class _SectionButton extends StatelessWidget {
  final SectionType section;
  final bool selected;
  final VoidCallback onTap;

  const _SectionButton({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: selected ? null : Border.all(color: AppColors.divider),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.22)
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                section.icon,
                color:
                    selected ? Colors.white : AppColors.primaryRed,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                section.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
