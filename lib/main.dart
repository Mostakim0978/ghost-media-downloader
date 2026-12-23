import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/ghost_theme.dart';
import 'data/services/app_controller.dart';
import 'ui/screens/main_shell.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF06040D),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final controller = AppController();
  await controller.init();

  runApp(GhostApp(controller: controller));
}

class GhostApp extends StatefulWidget {
  final AppController controller;

  const GhostApp({super.key, required this.controller});

  @override
  State<GhostApp> createState() => _GhostAppState();
}

class _GhostAppState extends State<GhostApp> {
  bool _splashDone = false;
  bool _forceOnboarding = false;

  @override
  Widget build(BuildContext context) {
    return GhostScope(
      controller: widget.controller,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final settings = widget.controller.settings;
          final showOnboarding =
              _forceOnboarding || !settings.onboardingCompleted;

          Widget home;
          if (!_splashDone) {
            home = SplashScreen(
              onFinished: () {
                if (mounted) setState(() => _splashDone = true);
              },
            );
          } else if (showOnboarding) {
            home = OnboardingScreen(
              onComplete: () async {
                await widget.controller.completeOnboarding();
                if (mounted) setState(() => _forceOnboarding = false);
              },
            );
          } else {
            home = MainShell(
              onReplayOnboarding: () => setState(() => _forceOnboarding = true),
            );
          }

          return MaterialApp(
            title: '${AppConstants.appName} — ${AppConstants.tagline}',
            debugShowCheckedModeBanner: false,
            themeMode: ThemeMode.dark,
            theme: GhostTheme.buildTheme(customAccent: settings.accentColor),
            darkTheme: GhostTheme.buildTheme(customAccent: settings.accentColor),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: home,
            ),
          );
        },
      ),
    );
  }
}
