import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_config.dart';
import '../services/remote_theme.dart';
import '../theme/app_theme.dart';
import '../screens/class_screen.dart';
import '../screens/class_picker_screen.dart';
import '../screens/favourites_screen.dart';
import '../screens/downloads_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/syllabus_screen.dart';

/// Hamburger menu (☰) — drawer.
///
/// * Classes (dropdown): 9th, 10th, 1st Year, 2nd Year
/// * Sections (dropdown): Notes, Test Papers, MCQs, Online Tests,
///   Pairing Scheme, Guess Papers, Text Books, Smart Syllabus
///   (section kholne par pehle class select hoti hai)
/// * Favourites, Downloads, Settings
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Row(
                  children: [
                    Image.asset('assets/images/zahidnotes_logo.png', height: 44),
                    SizedBox(width: 10),
                    Text(
                      'ZahidNotes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '9th • 10th • 1st Year • 2nd Year',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  'Notes, Tests, MCQs, Syllabus — sab kuch',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            onTap: () => Navigator.pop(context),
          ),
          ExpansionTile(
            leading: const Icon(Icons.class_outlined),
            title: const Text('Browse by Class'),
            children: [
              for (final c in classes)
                ListTile(
                  leading: Icon(Icons.bookmark, color: _classColor(c)),
                  title: Text('${c.name} Notes'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ClassScreen(classInfo: c),
                      ),
                    );
                  },
                ),
            ],
          ),
          ExpansionTile(
            leading: const Icon(Icons.grid_view_outlined),
            title: const Text('Sections'),
            children: [
              for (final s in SectionType.values)
                ListTile(
                  leading: Icon(s.icon, color: AppColors.primaryRed),
                  title: Text(s.title),
                  onTap: () {
                    Navigator.pop(context);
                    if (s == SectionType.syllabus) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SyllabusScreen(),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ClassPickerScreen(section: s),
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Favourites'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FavouritesScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Downloads (Offline)'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DownloadsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('Join Us',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.chat, color: Color(0xFF25D366)),
            title: const Text('WhatsApp Channel'),
            onTap: () => launchUrl(Uri.parse(AppLinks.whatsAppChannel),
                mode: LaunchMode.externalApplication),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined,
                color: Color(0xFFDB2777)),
            title: const Text('Instagram'),
            subtitle: const Text('@muhammad.usman.shb'),
            onTap: () => launchUrl(Uri.parse(AppLinks.instagram),
                mode: LaunchMode.externalApplication),
          ),
          ListTile(
            leading: const Icon(Icons.facebook, color: Color(0xFF1877F2)),
            title: const Text('Facebook Page'),
            onTap: () => launchUrl(Uri.parse(AppLinks.facebook),
                mode: LaunchMode.externalApplication),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              RemoteTheme.instance.text('footer'),
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Color _classColor(ClassInfo c) {
    switch (c.level) {
      case ClassLevel.ninth:
        return const Color(0xFF0891B2);
      case ClassLevel.tenth:
        return const Color(0xFF7C3AED);
      case ClassLevel.firstYear:
        return const Color(0xFFDC2626);
      case ClassLevel.secondYear:
        return const Color(0xFF16A34A);
    }
  }
}
