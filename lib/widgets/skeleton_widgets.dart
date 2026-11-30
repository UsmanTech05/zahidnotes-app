import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Skeleton / shimmer loading placeholders.
///
/// Pure Flutter — no package. [SkeletonShimmer] sweeps a light
/// gradient across its child; the shape placeholders below mimic the
/// real rows/cards so a loading list never flashes a bare spinner and
/// never jumps layout when the data arrives.
///
/// Used by the browse screens (class, syllabus, subject). The
/// post-list loading state lives in PostListView/PostTile, owned by
/// the content-screens worker — it can swap its LoadingView for
/// [SkeletonList] from here.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = AppRadii.md,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.skeletonBase,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Slides the shimmer gradient across [child].
class SkeletonShimmer extends StatefulWidget {
  final Widget child;

  const SkeletonShimmer({super.key, required this.child});

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: const [
                AppColors.skeletonBase,
                AppColors.skeletonHighlight,
                AppColors.skeletonBase,
              ],
              stops: const [0.2, 0.5, 0.8],
              transform: _SlideGradientTransform(
                _controller.value * 2 - 1,
              ),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlideGradientTransform extends GradientTransform {
  const _SlideGradientTransform(this.slide);

  final double slide;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}

/// Skeleton rows shaped like [PostTile]: a 64px thumbnail + title,
/// excerpt and date lines.
class SkeletonList extends StatelessWidget {
  final int itemCount;

  const SkeletonList({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        itemCount: itemCount,
        itemBuilder: (context, i) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 6,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(
                  width: 64,
                  height: 64,
                  borderRadius: AppRadii.sm,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      const SkeletonBox(height: 14),
                      const SizedBox(height: AppSpacing.sm),
                      FractionallySizedBox(
                        widthFactor: 0.7,
                        child: const SkeletonBox(height: 12),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FractionallySizedBox(
                        widthFactor: 0.4,
                        child: const SkeletonBox(height: 12),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Skeleton cards shaped like [ClassCard]: a 2-column grid with an
/// icon chip, a title line and a subtitle line per card.
class SkeletonGrid extends StatelessWidget {
  final int itemCount;
  final double childAspectRatio;

  const SkeletonGrid({
    super.key,
    this.itemCount = 4,
    this.childAspectRatio = 1.28,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.page,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: childAspectRatio,
        children: List.generate(itemCount, (_) {
          return Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: AppRadii.rXl,
              border: Border.all(color: AppColors.divider),
            ),
            padding: AppSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                SkeletonBox(width: 40, height: 40),
                SizedBox(height: 10),
                SkeletonBox(height: 16),
                SizedBox(height: 6),
                FractionallySizedBox(
                  widthFactor: 0.6,
                  child: SkeletonBox(height: 12),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Skeleton tiles shaped like the subject tiles on the class screen:
/// a 2-column grid of short rows (icon chip + title line).
class SkeletonSubjectGrid extends StatelessWidget {
  final int itemCount;

  const SkeletonSubjectGrid({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.page,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.6,
        children: List.generate(itemCount, (_) {
          return Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: AppRadii.rMd,
              border: Border.all(color: AppColors.divider),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: const Row(
              children: [
                SkeletonBox(width: 20, height: 20, borderRadius: 6),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: SkeletonBox(height: 14)),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Skeleton for a detail page (syllabus): a title block, a wide
/// content block and paragraph lines.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.page,
        children: const [
          FractionallySizedBox(
            widthFactor: 0.65,
            child: SkeletonBox(height: 22),
          ),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 180, borderRadius: AppRadii.lg),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.sm),
          FractionallySizedBox(
            widthFactor: 0.7,
            child: SkeletonBox(height: 12),
          ),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.sm),
          FractionallySizedBox(
            widthFactor: 0.55,
            child: SkeletonBox(height: 12),
          ),
        ],
      ),
    );
  }
}
