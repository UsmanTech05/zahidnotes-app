import 'package:flutter/material.dart';
import '../services/app_config.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// Website archive luxury card (Loop Item) ka app version:
/// big icon top-centre (no circle), badge pill, serif title,
/// pill button text-left + arrow in dark circle.
class LuxuryCard extends StatelessWidget {
  final String title;
  final String badge;
  final IconData icon;
  final SectionTheme theme;
  final VoidCallback onTap;
  final Widget? trailing;
  const LuxuryCard({
    super.key,
    required this.title,
    required this.badge,
    required this.icon,
    required this.theme,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      borderRadius: AppRadii.rXl,
      child: Container(
        decoration: BoxDecoration(
          gradient: theme.gradient,
          borderRadius: AppRadii.rXl,
          border: Border.all(color: theme.accent.withValues(alpha: 0.55)),
          boxShadow: AppShadows.elevated,
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const Spacer(),
                Icon(icon, size: 44, color: theme.accent),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: trailing ?? const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: theme.accent),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: theme.onCard,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
              decoration: BoxDecoration(
                color: theme.buttonBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      theme.buttonLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.buttonFg,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: theme.buttonFg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_forward,
                        size: 16, color: theme.buttonBg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
