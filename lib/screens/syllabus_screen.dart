import 'package:flutter/material.dart';
import '../models/wp_models.dart';
import '../services/api_service.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/skeleton_widgets.dart';
import 'post_detail_screen.dart';

/// Smart Syllabus (ALP) 2027 — all four classes.
///
/// The syllabus post comes live from the website (by slug). Its
/// View/Download table is the website's own — PDF links open
/// outside, in the browser / Drive.
class SyllabusScreen extends StatefulWidget {
  const SyllabusScreen({super.key});

  @override
  State<SyllabusScreen> createState() => _SyllabusScreenState();
}

class _SyllabusScreenState extends State<SyllabusScreen> {
  final ApiService _api = ApiService();
  ClassInfo _selected = classes[2]; // 1st Year default

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Syllabus (ALP) 2027')),
      body: Column(
        children: [
          // Class selector (chips)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.md,
              horizontal: AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider),
              ),
              boxShadow: AppShadows.card,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final c in classes)
                  ChoiceChip(
                    label: Text(c.name),
                    selected: _selected == c,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: AppTextStyles.label.copyWith(
                      color: _selected == c
                          ? Colors.white
                          : AppColors.textDark,
                    ),
                    side: BorderSide(
                      color: _selected == c
                          ? Colors.transparent
                          : AppColors.divider,
                    ),
                    onSelected: (_) {
                      setState(() => _selected = c);
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<WpPost?>(
              future: _api.fetchSyllabusPost(_selected),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SkeletonDetail();
                }
                if (snapshot.hasError || snapshot.data == null) {
                  return Center(
                    child: Padding(
                      padding: AppSpacing.page,
                      child: Text(
                        '${_selected.name} Smart Syllabus not found. Please check your internet.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  );
                }
                return PostDetailScreen(
                  post: snapshot.data!,
                  embedded: true,
                );
              },
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}
