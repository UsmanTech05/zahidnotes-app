import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_config.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Settings — About, links aur data saaf karne ke options.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// Soft tinted icon chip used as the leading icon of every row.
  Widget _iconChip(IconData icon, {Color color = AppColors.primaryRed}) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 21),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SectionHeader(title: 'About'),
          ),
          ListTile(
            leading: _iconChip(Icons.info_outline),
            title: const Text('About ZahidNotes'),
            subtitle: const Text(
              'Notes, tests, MCQs and syllabus for 9th, 10th, 1st Year and 2nd Year.',
            ),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'ZahidNotes',
                applicationVersion: '1.0.4',
                applicationIcon: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/zahidnotes_logo.png',
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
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
            leading: _iconChip(Icons.language),
            title: const Text('Visit Website'),
            subtitle: const Text('zahidnotes.com'),
            onTap: () => _openUrl(AppLinks.website),
          ),
          ListTile(
            leading: _iconChip(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            onTap: () => _openUrl(AppLinks.privacyPolicy),
          ),
          ListTile(
            leading: _iconChip(Icons.star_outline),
            title: const Text('Rate on Play Store'),
            onTap: () => _openUrl(AppLinks.playStoreUrl),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: SectionHeader(title: 'Data'),
          ),
          ListTile(
            leading: _iconChip(Icons.delete_outline),
            title: const Text('Clear Favourites'),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
            padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Text(
              'ZahidNotes v1.0.4 • com.zahidnotes.app',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
