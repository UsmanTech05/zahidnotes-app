import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Press feedback shared by every tappable card and button: a subtle
/// scale-down while pressed (via [InkWell.onHighlightChanged], so the
/// ripple and the scale share one gesture recogniser) on top of the
/// normal Material ripple.
class PressScale extends StatefulWidget {
  final VoidCallback onTap;
  final BorderRadius borderRadius;
  final Widget child;

  const PressScale({
    super.key,
    required this.onTap,
    required this.borderRadius,
    required this.child,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (value) {
          if (mounted) setState(() => _pressed = value);
        },
        borderRadius: widget.borderRadius,
        child: widget.child,
      ),
    );
  }
}

/// Rounded icon chip — a tinted square with a centred icon, used on
/// section tiles, subject tiles and section buttons.
class IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;

  const IconChip({
    super.key,
    required this.icon,
    required this.color,
    this.backgroundColor,
    this.size = 46,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Website-style red gradient button — same as the site's
/// `.zn-chapter-btn`.
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double fontSize;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fontSize = 15,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onPressed,
      borderRadius: AppRadii.rMd,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: AppRadii.rMd,
          boxShadow: AppShadows.brand,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button.copyWith(fontSize: fontSize),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Class gradient card (Home screen, class picker).
///
/// Layout is deliberately compact so the content always fits the
/// grid cell: a 40px icon chip, a one-line title and a one-line
/// subtitle, both ellipsised. The previous version (30px icon +
/// 19px title + two-line subtitle in a 1.55-aspect cell) overflowed
/// by ~20px on phones.
class ClassCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final IconData icon;
  final VoidCallback onTap;

  const ClassCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      borderRadius: AppRadii.rXl,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: AppRadii.rXl,
          boxShadow: AppShadows.elevated,
        ),
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconChip(
              icon: icon,
              color: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              size: 40,
              iconSize: 22,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium.copyWith(
                color: Colors.white,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: Colors.white70,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section tile (Notes, Test Papers, MCQs...) — icon chip + name.
///
/// Same overflow fix as [ClassCard]: a 46px icon chip, a title of
/// at most 2 lines and a one-line subtitle, all ellipsised, inside a
/// taller grid cell (aspect ~1.08 instead of 1.7). The old 48px
/// avatar + unbounded subtitle in a 1.7-aspect cell overflowed by
/// 20px ("BOTTOM OVERFLOWED BY 20 PIXELS") on every home card.
class SectionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const SectionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      borderRadius: AppRadii.rLg,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadii.rLg,
          border: Border.all(color: AppColors.divider),
          boxShadow: AppShadows.card,
        ),
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconChip(icon: icon, color: color),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11.5,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section heading — red accent bar + title + optional trailing note.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              trailing!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label,
            ),
          ),
        ],
      ],
    );
  }
}
