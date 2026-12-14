import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/post_list_view.dart';
import 'post_detail_screen.dart';

/// A class's section list — Notes, Test Papers, MCQs,
/// Pairing Scheme, Guess Papers, Text Books.
///
/// Data comes live from the class's category.
class SectionScreen extends StatelessWidget {
  final ClassInfo classInfo;
  final SectionType section;

  const SectionScreen({
    super.key,
    required this.classInfo,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    final api = ApiService();
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: classInfo.remoteGradient),
        ),
        title: Text(
          '${classInfo.name} ${section.title}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PostListView(
              section: section,
              load: () => api.fetchPosts(
                categoryId: section.categoryIdFor(classInfo),
              ),
              onTap: (post) {
                openPost(context, post);
              },
              emptyMessage:
                  'No ${section.title} found for ${classInfo.name} yet.',
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}
