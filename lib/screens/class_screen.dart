import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/common_widgets.dart';
import '../widgets/post_tile.dart';
import '../widgets/skeleton_widgets.dart';
import 'subject_screen.dart';

/// Class screen — subjects grouped:
/// Compulsory Subjects / Science / Arts (& Commerce).
///
/// Subjects come live from the API (under the Notes categories),
/// so the list updates as soon as a subject is added or removed
/// on the website.
class ClassScreen extends StatefulWidget {
  final ClassInfo classInfo;

  const ClassScreen({super.key, required this.classInfo});

  @override
  State<ClassScreen> createState() => _ClassScreenState();
}

class _ClassScreenState extends State<ClassScreen> {
  final ApiService _api = ApiService();
  late Future<Map<String, List<WpCategory>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.fetchSubjectsByGroup(widget.classInfo);
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: widget.classInfo.remoteGradient),
        ),
        title: Text('${widget.classInfo.name} Notes'),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<Map<String, List<WpCategory>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SkeletonSubjectGrid(itemCount: 6);
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message:
                        'Subjects could not load. Please check your internet.',
                    onRetry: () {
                      setState(() {
                        _future =
                            _api.fetchSubjectsByGroup(widget.classInfo);
                      });
                    },
                  );
                }
                final groups = snapshot.data ?? {};
                if (groups.isEmpty) {
                  return const EmptyView(
                    message: 'No subjects found for this class.',
                  );
                }
                final total =
                    groups.values.fold<int>(0, (sum, l) => sum + l.length);
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: AppSpacing.page,
                  children: [
                    Text(
                      '$total Subjects — Choose Your Subject',
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final entry in groups.entries) ...[
                      SectionHeader(
                        title: entry.key,
                        trailing: '${entry.value.length} subjects',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.6,
                        children: [
                          for (final subject in entry.value)
                            _subjectTile(context, subject),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                  ],
                );
              },
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _subjectTile(BuildContext context, WpCategory subject) {
    return PressScale(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubjectScreen(
              classInfo: widget.classInfo,
              subject: subject,
            ),
          ),
        );
      },
      borderRadius: AppRadii.rMd,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadii.rMd,
          border: Border.all(color: AppColors.divider),
          boxShadow: AppShadows.card,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            const IconChip(
              icon: Icons.menu_book,
              color: AppColors.primaryRed,
              size: 32,
              iconSize: 18,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                subject.name,
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
