import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

/// Launch splash — the new ZahidNotes emblem on the red brand
/// gradient. Shows briefly, then hands over to the Home screen.
///
/// There was no in-app splash before (the app opened straight on
/// Home); this screen exists so the new emblem is the first thing
/// users see. The Android launcher icon is untouched, and the red
/// brand chrome (#d60000 -> #7a0000) is unchanged.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _showFor = Duration(milliseconds: 1800);

  @override
  void initState() {
    super.initState();
    Future.delayed(_showFor, () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadii.rXxl,
                  boxShadow: AppShadows.elevated,
                ),
                child: ClipRRect(
                  borderRadius: AppRadii.rXxl,
                  child: Image.asset(
                    'assets/images/zahidnotes_logo.png',
                    width: 180,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 180,
                      height: 180,
                      color: Colors.white,
                      child: const Icon(
                        Icons.school,
                        size: 90,
                        color: AppColors.primaryRed,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'ZahidNotes',
                style: AppTextStyles.display.copyWith(
                  fontSize: 30,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Punjab Board • Notes & Tests',
                style: AppTextStyles.body.copyWith(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
