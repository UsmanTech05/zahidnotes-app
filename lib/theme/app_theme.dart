import 'package:flutter/material.dart';

/// ZahidNotes brand colours — the website (zahidnotes.com) colour scheme.
///
/// * Primary buttons: the website's red gradient #d60000 -> #7a0000
///   (the site's `.zn-chapter-btn` buttons).
/// * Each class has its own gradient, taken from the website's CSS.
class AppColors {
  static const Color primaryRed = Color(0xFFD60000);
  static const Color darkRed = Color(0xFF7A0000);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryRed, darkRed],
  );

  // Website homepage palette (homepage-live v2 blocks).
  static const Color navy = Color(0xFF0D2F66);
  static const Color navyDark = Color(0xFF17233B);
  static const Color siteBlue = Color(0xFF2563EB);
  static const Color gold = Color(0xFFE5B45A);

  // Class colours — website sections: 9th cyan, 10th purple,
  // 1st Year red, 2nd Year green.
  static const LinearGradient ninthGradient = LinearGradient(
    colors: [Color(0xFF0891B2), Color(0xFF22D3EE)],
  );
  static const LinearGradient tenthGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
  );
  static const LinearGradient firstYearGradient = LinearGradient(
    colors: [Color(0xFFDC2626), Color(0xFFF87171)],
  );
  static const LinearGradient secondYearGradient = LinearGradient(
    colors: [Color(0xFF16A34A), Color(0xFF4ADE80)],
  );

  static const Color background = Color(0xFFF6F8FC);
  static const Color card = Colors.white;
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color divider = Color(0xFFE5E7EB);

  /// Soft red tint for icon chips and highlights.
  static const Color primarySoft = Color(0xFFFDECEC);

  /// Soft shadow used by cards (light, single-direction).
  static const Color cardShadow = Color(0x14000000);

  /// Muted surface for secondary areas (chip bars, skeleton rows).
  static const Color surfaceMuted = Color(0xFFF1F2F4);

  /// Skeleton placeholder colours (see widgets/skeleton_widgets.dart).
  static const Color skeletonBase = Color(0xFFE5E7EB);
  static const Color skeletonHighlight = Color(0xFFF6F7F9);
}

/// Spacing rhythm — 4 / 8 / 16 / 24 with the in-between steps.
/// Every screen padding, gap and grid spacing comes from here so the
/// whole app breathes the same way.
class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Standard screen padding (16 on all sides).
  static const EdgeInsets page = EdgeInsets.all(lg);

  /// Standard horizontal screen padding.
  static const EdgeInsets pageHorizontal =
      EdgeInsets.symmetric(horizontal: lg);

  /// Standard card content padding.
  static const EdgeInsets card = EdgeInsets.all(14);

  /// Gap between major sections on a screen.
  static const double sectionGap = xl;

  /// Gap between items in a grid or list.
  static const double itemGap = md;
}

/// Card corner radii — one scale for the whole app.
class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 14;
  static const double xl = 16;
  static const double xxl = 20;

  static final BorderRadius rSm = BorderRadius.circular(sm);
  static final BorderRadius rMd = BorderRadius.circular(md);
  static final BorderRadius rLg = BorderRadius.circular(lg);
  static final BorderRadius rXl = BorderRadius.circular(xl);
  static final BorderRadius rXxl = BorderRadius.circular(xxl);
}

/// Soft shadows — a single light, downward shadow for cards, a
/// slightly deeper one for raised/gradient surfaces, and a red-tinted
/// one for primary gradient buttons.
class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: AppColors.cardShadow,
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: AppColors.cardShadow,
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> brand = [
    BoxShadow(
      color: Color(0x40D60000),
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];
}

/// Typography scale — the single source of truth for text.
/// Use these everywhere instead of inline font sizes; tint with
/// `.copyWith(color: ...)` where a style needs a different colour.
class AppTextStyles {
  /// Hero / screen title inside a header banner.
  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
    height: 1.2,
  );

  /// AppBar title / large section heading.
  static const TextStyle titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
    height: 1.25,
  );

  /// Section headings (SectionHeader, card titles on gradients).
  static const TextStyle titleMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
    height: 1.25,
  );

  /// Smaller headings (list headers, counts).
  static const TextStyle titleSmall = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
    height: 1.3,
  );

  /// Main body text on cards and rows.
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 15,
    color: AppColors.textDark,
    height: 1.4,
  );

  /// Default body text.
  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.textDark,
    height: 1.4,
  );

  /// Secondary body text (subtitles, helper lines).
  static const TextStyle bodySmall = TextStyle(
    fontSize: 13,
    color: AppColors.textMuted,
    height: 1.4,
  );

  /// Captions, footnotes, dates.
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: AppColors.textMuted,
    height: 1.4,
  );

  /// Button labels.
  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: Colors.white,
    height: 1.3,
  );

  /// Small semibold label (trailing notes on section headers).
  static const TextStyle label = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
    height: 1.3,
  );
}

class AppTheme {
  static ThemeData light() {
    const base = Colors.white;
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryRed,
        primary: AppColors.primaryRed,
        surface: base,
      ),
      textTheme: const TextTheme(
        displayLarge: AppTextStyles.display,
        titleLarge: AppTextStyles.titleLarge,
        titleMedium: AppTextStyles.titleMedium,
        titleSmall: AppTextStyles.titleSmall,
        bodyLarge: AppTextStyles.bodyLarge,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.bodySmall,
        labelLarge: AppTextStyles.button,
        labelMedium: AppTextStyles.label,
        labelSmall: AppTextStyles.caption,
      ),
      // Website header: white band, navy text, thin divider.
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.titleLarge.copyWith(
          color: AppColors.navy,
        ),
        iconTheme: const IconThemeData(color: AppColors.navy),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          textStyle: AppTextStyles.button,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 1,
        shadowColor: AppColors.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primaryRed,
        disabledColor: AppColors.surfaceMuted,
        labelStyle: AppTextStyles.label.copyWith(
          color: AppColors.textDark,
        ),
        secondaryLabelStyle: AppTextStyles.label.copyWith(
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xxl),
          side: const BorderSide(color: AppColors.divider),
        ),
        side: const BorderSide(color: AppColors.divider),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: Colors.white,
      ),
    );
  }
}
