import 'package:flutter/material.dart';
import 'services/ads_service.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_states.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdsService.init();
  runApp(const ZahidNotesApp());
}

class ZahidNotesApp extends StatelessWidget {
  const ZahidNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZahidNotes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light().copyWith(
        // Gentle slide + fade on every push, so navigation feels
        // smooth without slowing down (see
        // FadeSlidePageTransitionsBuilder).
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
            TargetPlatform.iOS: FadeSlidePageTransitionsBuilder(),
          },
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
