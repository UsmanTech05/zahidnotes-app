import 'package:flutter/material.dart';
import '../services/app_config.dart';
import '../services/ads_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'section_screen.dart';
import 'online_tests_screen.dart';

/// Pick a class first, then the section opens for that class.
///
/// Reached from the Home screen or the drawer when a section is tapped.
class ClassPickerScreen extends StatelessWidget {
  final SectionType section;

  const ClassPickerScreen({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      body: Padding(
        padding: AppSpacing.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: '${section.title} — Choose Your Class',
            ),
            const SizedBox(height: 6),
            const Text(
              'Select a class to continue.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                physics: const BouncingScrollPhysics(),
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.28,
                children: [
                  for (final c in classes)
                    ClassCard(
                      title: c.name,
                      subtitle: _classSubtitle(c),
                      gradient: c.remoteGradient,
                      icon: Icons.school_outlined,
                      onTap: () {
                        AdsService.maybeShowInterstitial();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => section == SectionType.onlineTests
                                ? OnlineTestsScreen(classInfo: c)
                                : SectionScreen(
                                    classInfo: c,
                                    section: section,
                                  ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _classSubtitle(ClassInfo c) {
    switch (c.level) {
      case ClassLevel.ninth:
        return 'Matric Part 1';
      case ClassLevel.tenth:
        return 'Matric Part 2';
      case ClassLevel.firstYear:
        return '11th Class';
      case ClassLevel.secondYear:
        return '12th Class';
    }
  }
}
