import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/firebase_options.dart';
import 'package:tealense/screens/create_account_screen.dart';
import 'package:tealense/screens/forgot_password_screen.dart';
import 'package:tealense/screens/main_shell.dart';
import 'package:tealense/screens/onboarding_screen.dart';
import 'package:tealense/screens/sign_in_screen.dart';
import 'package:tealense/screens/splash_screen.dart';
import 'package:tealense/services/auth_service.dart';
import 'package:tealense/services/connectivity_monitor.dart';
import 'package:tealense/state/onboarding_store.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/theme/theme_controller.dart';
import 'package:tealense/widgets/offline_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the saved light/dark choice before the first screen is drawn.
  await ThemeController.instance.load();

  // Has the first-time tutorial been seen on this phone?
  await OnboardingStore.load();

  // Start watching the internet connection (for the offline banner).
  ConnectivityMonitor.instance.start();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firebase remembers who signed in last time. If someone is signed in, load
  // their username and factory name and go straight to Home.
  await AuthService.instance.restore();
  runApp(
    TeaLenseApp(
      startRoute: AuthService.instance.isSignedIn ? '/home' : '/signin',
    ),
  );
}

class TeaLenseApp extends StatefulWidget {
  const TeaLenseApp({super.key, required this.startRoute});

  /// '/home' if someone is already signed in, otherwise '/signin'.
  final String startRoute;

  @override
  State<TeaLenseApp> createState() => _TeaLenseAppState();
}

class _TeaLenseAppState extends State<TeaLenseApp> {
  @override
  void initState() {
    super.initState();
    ThemeController.instance.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeController.instance.removeListener(_onThemeChanged);
    super.dispose();
  }

  /// Dark mode was switched. The colours are read from AppColors, so every
  /// widget has to build again (including ones marked const). Their state,
  /// such as the open tab or the camera, is kept.
  void _onThemeChanged() {
    setState(() {});
    void markDirty(Element element) {
      element.markNeedsBuild();
      element.visitChildren(markDirty);
    }

    (context as Element).visitChildren(markDirty);
  }

  Route<dynamic> _buildRoute(RouteSettings settings) {
    final Widget page;
    switch (settings.name) {
      case '/splash':
        page = const SplashScreen();
      case '/onboarding':
        page = const OnboardingScreen();
      case '/home':
        page = const MainShell();
      case '/create':
        page = const CreateAccountScreen();
      case '/forgot':
        page = const ForgotPasswordScreen();
      case '/signin':
      default:
        page = const SignInScreen();
    }
    // Soft cross-fade between the auth screens.
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = AppColors.dark ? Brightness.dark : Brightness.light;

    return MaterialApp(
      title: 'TeaLense',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          brightness: brightness,
        ),
        scaffoldBackgroundColor: AppColors.dashboardBg,
      ),
      // Start with only the sign in screen in the navigator. (With a plain
      // initialRoute, Flutter also adds a hidden '/' route underneath it.)
      onGenerateInitialRoutes: (_) => [
        // The splash screen decides where to go next: the tutorial (first
        // time), Home (signed in), or the sign in screen.
        _buildRoute(const RouteSettings(name: '/splash')),
      ],
      onGenerateRoute: _buildRoute,
      // Shows the offline banner above every screen.
      builder: (context, child) =>
          OfflineGate(child: child ?? const SizedBox.shrink()),
    );
  }
}