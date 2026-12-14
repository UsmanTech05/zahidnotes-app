import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../services/remote_theme.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/common_widgets.dart';
import 'class_picker_screen.dart';
import 'class_screen.dart';
import 'online_tests_screen.dart';
import 'post_detail_screen.dart';
import 'search_screen.dart';
import 'section_screen.dart';
import 'syllabus_screen.dart';

/// Home — website homepage jaisa: light hero + search, Smart
/// Syllabus Notice Board, E-Sheet button, 6 section chips, class
/// sections (9th cyan / 10th purple / 1st red / 2nd green),
/// Recent Posts, Join Us, footer. Data live zahidnotes.com se.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  late final Future<List<WpPost>> _recent = _api.fetchRecentPosts();
  static const _chips = [
    SectionType.notes,
    SectionType.guessPapers,
    SectionType.pairingScheme,
    SectionType.testPapers,
    SectionType.onlineTests,
    SectionType.mcqs,
  ];

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  void _openSection(ClassInfo c, SectionType s) {
    final Widget page = switch (s) {
      SectionType.onlineTests => OnlineTestsScreen(classInfo: c),
      SectionType.syllabus => const SyllabusScreen(),
      SectionType.notes => ClassScreen(classInfo: c),
      _ => SectionScreen(classInfo: c, section: s),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _external(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Image.asset(
          'assets/images/zahidnotes_logo.png',
          height: 38,
          errorBuilder: (_, _, _) => const Text('ZahidNotes'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _hero(context),
                  const SizedBox(height: 14),
                  _noticeBoard(context),
                  const SizedBox(height: 12),
                  _eSheetButton(),
                  const AdSlot(),
                  const SectionHeader(title: 'Quick Access'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _chips)
                        ActionChip(
                          avatar: Icon(s.icon, size: 18, color: s.chipColor),
                          label: Text(s.title),
                          side: BorderSide(color: s.chipColor),
                          backgroundColor:
                              s.chipColor.withValues(alpha: 0.08),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClassPickerScreen(section: s),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  for (final c in classes) ...[
                    _classSection(context, c),
                    const SizedBox(height: 18),
                  ],
                  const SectionHeader(title: 'Recent Posts'),
                  const SizedBox(height: 10),
                  _recentPosts(),
                  const AdSlot(),
                  const SectionHeader(title: 'Join Us'),
                  const SizedBox(height: 10),
                  _joinButton(
                    'WhatsApp Channel',
                    'Join for daily updates',
                    Icons.chat,
                    const Color(0xFF25D366),
                    AppLinks.whatsAppChannel,
                  ),
                  _joinButton(
                    'Instagram',
                    '@muhammad.usman.shb',
                    Icons.camera_alt_outlined,
                    const Color(0xFFDB2777),
                    AppLinks.instagram,
                  ),
                  _joinButton(
                    'Facebook Page',
                    'Follow for updates',
                    Icons.facebook,
                    const Color(0xFF1877F2),
                    AppLinks.facebook,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: RemoteTheme.instance.color('navy'),
                      borderRadius: AppRadii.rLg,
                    ),
                    child: Text(
                      RemoteTheme.instance.text('footer'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
        ),
        borderRadius: AppRadii.rXl,
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            RemoteTheme.instance.text('heroTitle'),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            RemoteTheme.instance.text('heroSubtitle'),
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 14),
          PressScale(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            borderRadius: AppRadii.rLg,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadii.rLg,
                border: Border.all(color: AppColors.divider),
                boxShadow: AppShadows.card,
              ),
              child: const Row(
                children: [
                  Icon(Icons.search, color: AppColors.siteBlue),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Search notes, tests, MCQs...',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noticeBoard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RemoteTheme.instance.color('amberBg'),
        borderRadius: AppRadii.rXl,
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign_outlined, color: Color(0xFF92400E)),
              SizedBox(width: 8),
              Text(
                RemoteTheme.instance.text('noticeTitle'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF92400E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            RemoteTheme.instance.text('noticeText'),
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in classes)
                ActionChip(
                  label: Text('${c.name} Smart Syllabus'),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFF59E0B)),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SyllabusScreen(),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _eSheetButton() {
    return PressScale(
      onTap: () => _external(AppLinks.eSheet),
      borderRadius: AppRadii.rXl,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.navy, AppColors.siteBlue],
          ),
          borderRadius: AppRadii.rXl,
          boxShadow: AppShadows.elevated,
        ),
        child: const Row(
          children: [
            Icon(Icons.description_outlined, color: Colors.white, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'E-Sheet Maker',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Free Maths & Science practice sheets banayen',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _classSection(BuildContext context, ClassInfo c) {
    final color = c.remoteGradient.colors.first;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadii.rXl,
        border: Border.all(color: color.withValues(alpha: 0.35)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: c.remoteGradient,
                  borderRadius: AppRadii.rMd,
                ),
                child: const Icon(Icons.school_outlined,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                c.name,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _chips)
                ActionChip(
                  avatar: Icon(s.icon, size: 16, color: s.chipColor),
                  label: Text(s.title),
                  backgroundColor: s.chipColor.withValues(alpha: 0.08),
                  side: BorderSide(
                      color: s.chipColor.withValues(alpha: 0.5)),
                  onPressed: () => _openSection(c, s),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentPosts() {
    return FutureBuilder<List<WpPost>>(
      future: _recent,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return const Text('Recent posts load nahi ho sakay.',
              style: AppTextStyles.bodySmall);
        }
        return Column(
          children: [
            for (final post in posts)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.article_outlined,
                      color: AppColors.siteBlue),
                  title: Text(
                    post.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    post.date.length >= 10
                        ? post.date.substring(0, 10)
                        : '',
                    style: AppTextStyles.caption,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPost(context, post),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _joinButton(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    String url,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PressScale(
        onTap: () => _external(url),
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadii.rLg,
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
