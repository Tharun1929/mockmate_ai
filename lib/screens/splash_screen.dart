import 'package:flutter/material.dart';
import 'dart:async';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../widgets/glass_container.dart';
import '../services/auth_service.dart';
import 'onboarding_screen.dart';
import 'home_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _loadingController;
  late AnimationController _pulseController;
  
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoRotationAnimation;
  late Animation<double> _logoOpacityAnimation;
  late Animation<Offset> _textSlideAnimation;
  late Animation<double> _textOpacityAnimation;
  late Animation<double> _loadingOpacityAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
    _navigateToNextScreen();
  }

  void _initializeAnimations() {
    // Logo animations with rotation and scale
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );
    
    _logoScaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    ));
    
    _logoRotationAnimation = Tween<double>(
      begin: -0.1,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
    ));
    
    _logoOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
    ));

    // Text slide and fade animations
    _textController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _textSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOutCubic,
    ));
    
    _textOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeInOut,
    ));

    // Loading animation
    _loadingController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _loadingOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _loadingController,
      curve: Curves.easeInOut,
    ));

    // Pulse animation for logo
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.03,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  void _startAnimations() {
    // Start logo animation
    _logoController.forward();
    
    // Start pulse animation after logo appears
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _pulseController.repeat(reverse: true);
      }
    });
    
    // Start text animation after logo starts
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _textController.forward();
      }
    });
    
    // Start loading animation after text starts
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        _loadingController.forward();
      }
    });
  }

  void _navigateToNextScreen() async {
    // Wait for splash duration
    await Future.delayed(AppConstants.splashDuration);
    
    if (!mounted) return;

    // Check if user is already logged in
    final authService = AuthService();
    final isLoggedIn = await authService.isLoggedIn();
    
    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              isLoggedIn ? const HomeDashboard() : const OnboardingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _loadingController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? AppTheme.backgroundColor : AppTheme.lightBackgroundColor;
    final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradient,
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ResponsiveUtils.getMaxWidth(context),
              ),
              child: Padding(
                padding: ResponsiveUtils.getResponsivePadding(context),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo Section with enhanced animations
                    AnimatedBuilder(
                      animation: Listenable.merge([_logoController, _pulseController]),
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _logoScaleAnimation.value * _pulseAnimation.value,
                          child: Transform.rotate(
                            angle: _logoRotationAnimation.value * 2 * 3.14159,
                            child: Opacity(
                              opacity: _logoOpacityAnimation.value,
                              child: _buildLogo(isDark),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    SizedBox(height: AppConstants.paddingXL),
                    
                    // App Name with slide animation
                    AnimatedBuilder(
                      animation: _textController,
                      builder: (context, child) {
                        return SlideTransition(
                          position: _textSlideAnimation,
                          child: FadeTransition(
                            opacity: _textOpacityAnimation,
                            child: _buildAppName(isDark),
                          ),
                        );
                      },
                    ),
                    
                    SizedBox(height: AppConstants.paddingS),
                    
                    // Tagline with slide animation
                    AnimatedBuilder(
                      animation: _textController,
                      builder: (context, child) {
                        return SlideTransition(
                          position: _textSlideAnimation,
                          child: FadeTransition(
                            opacity: _textOpacityAnimation,
                            child: _buildTagline(isDark),
                          ),
                        );
                      },
                    ),
                    
                    SizedBox(height: AppConstants.paddingXXXL),
                    
                    // Enhanced Loading Indicator
                    AnimatedBuilder(
                      animation: _loadingController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _loadingOpacityAnimation,
                          child: _buildLoadingIndicator(isDark),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(bool isDark) {
    final logoSize = ResponsiveUtils.getLogoSize(context);
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final primaryVariant = isDark ? AppTheme.primaryVariant : AppTheme.lightPrimaryColor;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final bgColor = isDark ? Colors.white : AppTheme.lightBackgroundColor;
    final shadowColor = isDark ? Colors.black : Colors.black;
    
    return Container(
      width: logoSize,
      height: logoSize,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            bgColor,
            bgColor.withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusXXL),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.15),
            blurRadius: 30,
            offset: const Offset(0, 15),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.3),
            blurRadius: 40,
            offset: const Offset(0, 20),
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Container(
          padding: EdgeInsets.all(logoSize * 0.15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor, primaryVariant],
            ),
            borderRadius: BorderRadius.circular(AppConstants.radiusXL),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.psychology_outlined,
            size: logoSize * 0.4,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildAppName(bool isDark) {
    final fontSize = ResponsiveUtils.getResponsiveFontSize(
      context,
      mobile: 36.0,
      tablet: 40.0,
      desktop: 44.0,
    );
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final shadowColor = isDark ? Colors.black : Colors.black;
    
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: [textColor, textColor],
      ).createShader(bounds),
      child: Text(
        AppConstants.appName,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: 1.2,
          shadows: [
            Shadow(
              color: shadowColor.withValues(alpha: 0.2),
              offset: const Offset(0, 2),
              blurRadius: 8,
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildTagline(bool isDark) {
    final fontSize = ResponsiveUtils.getResponsiveFontSize(
      context,
      mobile: 16.0,
      tablet: 18.0,
      desktop: 20.0,
    );
    final textColor = isDark ? Colors.white.withValues(alpha: 0.9) : AppTheme.lightTextPrimary.withValues(alpha: 0.9);
    final shadowColor = isDark ? Colors.black : Colors.black;
    
    return Text(
      AppConstants.appTagline,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        color: textColor,
        letterSpacing: 1.0,
        shadows: [
          Shadow(
            color: shadowColor.withValues(alpha: 0.15),
            offset: const Offset(0, 1),
            blurRadius: 4,
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildLoadingIndicator(bool isDark) {
    final textColor = isDark ? Colors.white.withValues(alpha: 0.85) : AppTheme.lightTextPrimary.withValues(alpha: 0.85);
    final dotColor = isDark ? Colors.white.withValues(alpha: 0.9) : AppTheme.lightTextPrimary.withValues(alpha: 0.9);
    final shadowColor = isDark ? Colors.black : Colors.black;
    
    return Column(
      children: [
        // Modern loading animation with dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            return TweenAnimationBuilder<double>(
              duration: Duration(milliseconds: 600 + (index * 200)),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 14 * value,
                  height: 14 * value,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: dotColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                );
              },
            );
          }),
        ),
        SizedBox(height: AppConstants.paddingM),
        Text(
          'Preparing your interview experience...',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: textColor,
            letterSpacing: 0.8,
            shadows: [
              Shadow(
                color: shadowColor.withValues(alpha: 0.1),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }
}