import 'package:flutter/material.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/common_widgets.dart';
import 'class_screen.dart';
import 'class_picker_screen.dart';
import 'search_screen.dart';
import 'syllabus_screen.dart';

/// Home screen — classes, sections and Smart Syllabus.
///
/// Professional, premium learning-app layout: Z-logo header, search,
/// class cards, section grid and the Smart Syllabus banner. All
/// text is English; all data is live from zahidnotes.com.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
          ),
        ),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(2),
                child: Image.asset(
                  'assets/icon/icon.png',
                  width: 30,
                  height: 30,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.school,
                    size: 26,
                    color: AppColors.primaryRed,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ZahidNotes',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'Punjab Board • Notes & Tests',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search bar
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SearchScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.search, color: AppColors.textMuted),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Search notes, tests, MCQs...',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                          Icon(
                            Icons.tune,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionHeader(
                    title: 'Select Your Class',
                    trailing: '4 Classes',
                  ),
                  const SizedBox(height: 12),
                  // Class cards — 2x2 grid, tall cells so titles fit.
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.28,
                    children: [
                      for (final c in classes)
                        ClassCard(
                          title: c.name,
                          subtitle: _classSubtitle(c),
                          gradient: c.gradient,
                          icon: Icons.school_outlined,
                          onTap: () {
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
                  const SizedBox(height: 28),
                  const SectionHeader(title: 'Browse by Section'),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose a section, then your class — live data from zahidnotes.com.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.08,
                    children: [
                      for (final s in SectionType.values)
                        SectionTile(
                          title: s.title,
                          subtitle: _sectionSubtitle(s),
                          icon: s.icon,
                          color: _sectionColor(s),
                          onTap: () {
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
                                  builder: (_) =>
                                      ClassPickerScreen(section: s),
                                ),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Smart Syllabus banner (kept as-is)
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SyllabusScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.picture_as_pdf_outlined,
                            color: Colors.white,
                            size: 36,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Smart Syllabus (ALP) 2027',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'View / Download PDFs for all classes',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'All content comes live from zahidnotes.com — new notes or tests on the website appear here automatically.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      height: 1.5,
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

  String _classSubtitle(ClassInfo c) {
    switch (c.level) {
      case ClassLevel.ninth:
        return 'Matric Part 1 • 20 Subjects';
      case ClassLevel.tenth:
        return 'Matric Part 2 • 21 Subjects';
      case ClassLevel.firstYear:
        return '11th Class • 30 Subjects';
      case ClassLevel.secondYear:
        return '12th Class • 29 Subjects';
    }
  }

  String _sectionSubtitle(SectionType s) {
    switch (s) {
      case SectionType.notes:
        return 'PDF notes — all subjects';
      case SectionType.onlineTests:
        return 'Chapter & topic tests';
      case SectionType.testPapers:
        return 'Chapter-wise papers';
      case SectionType.mcqs:
        return 'Subject-wise MCQs';
      case SectionType.pairingScheme:
        return 'Paper pattern 2026-27';
      case SectionType.guessPapers:
        return 'Important questions';
      case SectionType.textBooks:
        return 'Punjab Board books';
      case SectionType.syllabus:
        return 'ALP Smart Syllabus';
    }
  }

  Color _sectionColor(SectionType s) {
    switch (s) {
      case SectionType.notes:
        return AppColors.primaryRed;
      case SectionType.onlineTests:
        return const Color(0xFF6D28D9);
      case SectionType.testPapers:
        return const Color(0xFF1D4ED8);
      case SectionType.mcqs:
        return const Color(0xFF0F766E);
      case SectionType.pairingScheme:
        return const Color(0xFFB45309);
      case SectionType.guessPapers:
        return const Color(0xFFBE185D);
      case SectionType.textBooks:
        return const Color(0xFF334155);
      case SectionType.syllabus:
        return AppColors.primaryRed;
    }
  }
}
