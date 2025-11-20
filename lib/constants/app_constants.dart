class AppConstants {
  // App Information
  static const String appName = 'MockMate AI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Practice. Improve. Succeed.';
  
  // Navigation Routes
  static const String splashRoute = '/';
  static const String homeRoute = '/home';
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  static const String dashboardRoute = '/dashboard';
  
  // Animation Durations
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration fadeInDuration = Duration(milliseconds: 600);
  static const Duration slideInDuration = Duration(milliseconds: 500);
  static const Duration buttonPressDuration = Duration(milliseconds: 150);
  
  // Responsive Breakpoints
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;
  
  // Spacing - Refined for better visual hierarchy
  static const double paddingXXS = 2.0;
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 12.0;
  static const double paddingL = 16.0;
  static const double paddingXL = 24.0;
  static const double paddingXXL = 32.0;
  static const double paddingXXXL = 48.0;
  
  // Border Radius - Consistent with modern design
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusXXL = 24.0;
  static const double radiusRound = 100.0; // For circular elements
  
  // Logo Dimensions
  static const double logoSizeMobile = 120.0;
  static const double logoSizeTablet = 160.0;
  static const double logoSizeDesktop = 200.0;
  
  // Card Dimensions
  static const double cardElevation = 4.0;
  static const double cardBorderRadius = 16.0;
  
  // Button Dimensions
  static const double buttonMinHeight = 56.0;
  static const double buttonBorderRadius = 16.0;
  
  // Input Field Dimensions
  static const double inputFieldHeight = 56.0;
  static const double inputFieldBorderRadius = 16.0;

  // OAuth / API configuration
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );
  static const String _googleClientFallback =
      'DUMMY_WEB_CLIENT_ID.apps.googleusercontent.com';

  static String get googleWebClientIdOrFallback =>
      googleWebClientId.isEmpty ? _googleClientFallback : googleWebClientId;

  static bool get isGoogleWebClientConfigured => googleWebClientId.isNotEmpty;

  // Shared storage keys
  static const String recentInterviewTipsKey = 'recent_interview_tips';
}