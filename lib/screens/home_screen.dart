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

/// Home — professional UI: navy gradient header (logo + search),
/// class cards grid, section tiles grid, Smart Syllabus strip,
/// E-Sheet, Recent Posts, Join Us, footer. Data live website se.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  late final Future<List<WpPost>> _recent = _api.fetchRecentPosts();
  static const _sections = [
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
      backgroundColor: const Color(0xFFF4F6FB),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _header(context),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
                  sliver: SliverList.list(children: [
                    _heading('Select Your Class', 'Apni class choose karen'),
                    const SizedBox(height: 12),
                    _classGrid(context),
                    const SizedBox(height: 24),
                    _heading('Study Material', 'Har section aik tap par'),
                    const SizedBox(height: 12),
                    _sectionGrid(context),
                    const AdSlot(),
                    _noticeStrip(context),
                    const SizedBox(height: 12),
                    _eSheetCard(),
                    const SizedBox(height: 24),
                    _heading('Recent Posts', 'Website par latest updates'),
                    const SizedBox(height: 12),
                    _recentPosts(),
                    const AdSlot(),
                    _heading('Join Us', 'Daily updates ke liye follow karen'),
                    const SizedBox(height: 12),
                    _joinRow(),
                    const SizedBox(height: 22),
                    Text(
                      RemoteTheme.instance.text('footer'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                  ]),
                ),
              ],
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final navy = RemoteTheme.instance.color('navy');
    return SliverAppBar(
      expandedHeight: 196,
      pinned: true,
      elevation: 0,
      backgroundColor: navy,
      iconTheme: const IconThemeData(color: Colors.white),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [navy, const Color(0xFF123A7A), AppColors.siteBlue],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(56, 10, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/zahidnotes_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.school, size: 28),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ZahidNotes',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2)),
                            Text('Punjab Board - Notes, Tests & MCQs',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PressScale(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SearchScreen()),
                    ),
                    borderRadius: BorderRadius.circular(28),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 14,
                              offset: Offset(0, 6)),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.search, color: AppColors.siteBlue),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('Search notes, tests, MCQs...',
                                style:
                                    TextStyle(color: AppColors.textMuted)),
                          ),
                          Icon(Icons.tune,
                              color: AppColors.textMuted, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String title, String subtitle) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _classGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.55,
      children: [
        for (final c in classes)
          PressScale(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ClassScreen(classInfo: c)),
            ),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: c.remoteGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 12,
                      offset: Offset(0, 6)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.school,
                            color: Colors.white, size: 21),
                      ),
                      const Icon(Icons.arrow_forward,
                          color: Colors.white70, size: 19),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const Text('Notes - Tests - MCQs',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _sectionGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.92,
      children: [
        for (final s in _sections)
          PressScale(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ClassPickerScreen(section: s)),
            ),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE8ECF4)),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 10,
                      offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: s.chipColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(s.icon, color: s.chipColor, size: 25),
                  ),
                  const SizedBox(height: 9),
                  Text(s.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyDark)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _noticeStrip(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SyllabusScreen()),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFCD34D)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.campaign,
                  color: Colors.white, size: 25),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(RemoteTheme.instance.text('noticeTitle'),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFF92400E))),
                  Text(RemoteTheme.instance.text('noticeText'),
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF92400E))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF92400E)),
          ],
        ),
      ),
    );
  }

  Widget _eSheetCard() {
    return PressScale(
      onTap: () => _external(AppLinks.eSheet),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.navyDark, AppColors.navy]),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
                color: Color(0x2A000000),
                blurRadius: 12,
                offset: Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.description,
                  color: AppColors.navyDark, size: 25),
            ),
            const SizedBox(width: 13),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('E-Sheet Maker',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  Text('Free Maths & Science practice sheets',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _recentPosts() {
    return FutureBuilder<List<WpPost>>(
      future: _recent,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return const Text('Recent posts load nahi ho sakay.',
              style: AppTextStyles.bodySmall);
        }
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8ECF4)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < posts.length; i++) ...[
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.siteBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.article,
                        color: AppColors.siteBlue, size: 21),
                  ),
                  title: Text(posts[i].title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13.5)),
                  subtitle: Text(
                      posts[i].date.length >= 10
                          ? posts[i].date.substring(0, 10)
                          : '',
                      style: AppTextStyles.caption),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.textMuted),
                  onTap: () => openPost(context, posts[i]),
                ),
                if (i != posts.length - 1)
                  const Divider(height: 1, indent: 70, endIndent: 14),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _joinRow() {
    final items = [
      ('WhatsApp', Icons.chat, const Color(0xFF25D366),
          AppLinks.whatsAppChannel),
      ('Instagram', Icons.camera_alt, const Color(0xFFDB2777),
          AppLinks.instagram),
      ('Facebook', Icons.facebook, const Color(0xFF1877F2),
          AppLinks.facebook),
    ];
    return Row(
      children: [
        for (final (label, icon, color, url) in items) ...[
          Expanded(
            child: PressScale(
              onTap: () => _external(url),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(icon, color: Colors.white, size: 25),
                    const SizedBox(height: 6),
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
          if (label != 'Facebook') const SizedBox(width: 10),
        ],
      ],
    );
  }
}
