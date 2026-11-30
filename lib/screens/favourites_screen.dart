import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/skeleton_widgets.dart';
import '../widgets/post_tile.dart';
import 'post_detail_screen.dart';

/// Favourites — user ne jo posts save ki hain.
class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  late Future<List<WpPost>> _future;

  @override
  void initState() {
    super.initState();
    _future = StorageService.getFavourites();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: FutureBuilder<List<WpPost>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList();
          }
          final posts = snapshot.data ?? [];
          if (posts.isEmpty) {
            return const AppEmptyState(
              icon: Icons.favorite_border,
              title: 'No favourites yet',
              subtitle: 'Tap the heart icon on any post to save it here.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: posts.length,
            itemBuilder: (context, i) {
              return PostTile(
                post: posts[i],
                onTap: () async {
                  await openPost(context, posts[i]);
                  // Wapas aane par list refresh karein (unfavourite ho
                  // sakta hai).
                  setState(() {
                    _future = StorageService.getFavourites();
                  });
                },
                trailing: IconButton(
                  icon: const Icon(
                    Icons.favorite,
                    color: AppColors.primaryRed,
                  ),
                  tooltip: 'Remove from favourites',
                  onPressed: () async {
                    await StorageService.toggleFavourite(posts[i]);
                    setState(() {
                      _future = StorageService.getFavourites();
                    });
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
