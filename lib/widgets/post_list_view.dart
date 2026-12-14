import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/app_config.dart';
import 'banner_ad_widget.dart';
import 'post_tile.dart';

/// Kisi bhi post list ke liye — loading / error / khaali states
/// aik jaisi rehti hain. Retry par data dobara load hota hai.
class PostListView extends StatefulWidget {
  final Future<List<WpPost>> Function() load;
  final void Function(WpPost post) onTap;
  final String emptyMessage;
  final SectionType section;
  final bool showAds;

  const PostListView({
    super.key,
    required this.load,
    required this.onTap,
    this.emptyMessage = 'Nothing here yet.',
    this.section = SectionType.notes,
    this.showAds = true,
  });

  @override
  State<PostListView> createState() => _PostListViewState();
}

class _PostListViewState extends State<PostListView> {
  late Future<List<WpPost>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  void _retry() {
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<WpPost>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: 'Could not load. Please check your internet.',
            onRetry: _retry,
          );
        }
        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return EmptyView(message: widget.emptyMessage);
        }
        // Har 6 cards ke baad aik in-content ad slot (website jaisa).
        final adEvery = widget.showAds ? 6 : 0;
        final adCount = adEvery == 0 ? 0 : posts.length ~/ adEvery;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: posts.length + adCount,
          itemBuilder: (context, i) {
            if (adEvery > 0 && (i + 1) % (adEvery + 1) == 0) {
              return const AdSlot();
            }
            final index = adEvery == 0 ? i : i - (i ~/ (adEvery + 1));
            return PostTile(
              post: posts[index],
              section: widget.section,
              onTap: () => widget.onTap(posts[index]),
            );
          },
        );
      },
    );
  }
}
