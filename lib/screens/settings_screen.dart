import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_config.dart';
import '../services/storage_service.dart';

/// Settings — About, links aur data saaf karne ke options.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About ZahidNotes'),
            subtitle: const Text(
              'Notes, tests, MCQs and syllabus for 9th, 10th, 1st Year and 2nd Year.',
            ),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'ZahidNotes',
                applicationVersion: '1.0.1',
                applicationLegalese:
                    'Data: live from zahidnotes.com (WordPress REST API).',
                children: const [
                  SizedBox(height: 12),
                  Text(
                    'All data in this app comes live from the website. When the website is updated, the app updates too.',
                  ),
                ],
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Visit Website'),
            subtitle: const Text('zahidnotes.com'),
            onTap: () => _openUrl(AppLinks.website),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            onTap: () => _openUrl(AppLinks.privacyPolicy),
          ),
          ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('Rate on Play Store'),
            onTap: () => _openUrl(AppLinks.playStoreUrl),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Clear Favourites'),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Clear Favourites?'),
                  content: const Text(
                    'All favourite posts will be deleted.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                final favs = await StorageService.getFavourites();
                for (final p in favs) {
                  await StorageService.toggleFavourite(p);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Favourites cleared.'),
                    ),
                  );
                }
              }
            },
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'ZahidNotes v1.0.1 • com.zahidnotes.app',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
