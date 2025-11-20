import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'constants/app_constants.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Suppress DevTools connection warnings (these are harmless and don't affect app functionality)
  FlutterError.onError = (FlutterErrorDetails details) {
    // Filter out DevTools-related warnings
    final errorString = details.exception.toString();
    if (errorString.contains('ext.flutter.connectedVmServiceUri') ||
        errorString.contains('ext.flutter.activeDevToolsServerAddress') ||
        errorString.contains('Unknown method') ||
        errorString.contains('DevTools') ||
        errorString.contains('DWDS error') ||
        errorString.contains('vm service URI') ||
        errorString.contains('Deep links to DevTools')) {
      // Silently ignore DevTools connection warnings - these are harmless
      return;
    }
    // Log other errors normally
    FlutterError.presentError(details);
  };
  
  // Handle platform errors (for web)
  if (kDebugMode && kIsWeb) {
    // In debug mode on web, these DevTools warnings are expected
    // They don't affect app functionality
  }
  
  // Initialize Firebase with platform-specific options
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    // If Firebase initialization fails, continue without it
    if (kDebugMode) {
      print('Firebase initialization failed: $e');
    }
  }
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812), // iPhone X design size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        final themeProvider = Provider.of<ThemeProvider>(context);
        
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}