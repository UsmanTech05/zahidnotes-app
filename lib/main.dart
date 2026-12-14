import 'package:flutter/material.dart';
import 'services/ads_service.dart';
import 'services/remote_theme.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_states.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdsService.init();
  await RemoteTheme.instance.load();
  runApp(const ZahidNotesApp());
}

class ZahidNotesApp extends StatelessWidget {
  const ZahidNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: RemoteTheme.instance.revision,
      builder: (context, _, _) => MaterialApp(
      title: 'ZahidNotes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light().copyWith(
        scaffoldBackgroundColor: RemoteTheme.instance.color('bg'),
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
      ),
    );
  }
}
