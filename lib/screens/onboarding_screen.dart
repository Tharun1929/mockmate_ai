import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'dart:math' as math;
import '../models/onboarding_model.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../widgets/glass_container.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late AnimationController _pulseController;
  late AnimationController _floatingController;
  late AnimationController _buttonController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _floatingAnimation;
  late Animation<double> _buttonScaleAnimation;
  
  int currentPage = 0;
  final List<OnboardingModel> onboardingData = OnboardingData.getOnboardingData();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _initializeAnimations();
    _startAnimations();
  }

  void _initializeAnimations() {
    // Main content animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
    ));
    
    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    ));

    // Pulse animation for illustration
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.04,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Floating animation for background elements
    _floatingController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    
    _floatingAnimation = Tween<double>(
      begin: -15.0,
      end: 15.0,
    ).animate(CurvedAnimation(
      parent: _floatingController,
      curve: Curves.easeInOut,
    ));

    // Button animation
    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _buttonScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _buttonController,
      curve: Curves.easeInOut,
    ));
  }

  void _startAnimations() {
    _animationController.forward();
    _pulseController.repeat(reverse: true);
    _floatingController.repeat(reverse: true);
  }

  void _restartAnimations() {
    _animationController.reset();
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    _pulseController.dispose();
    _floatingController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      currentPage = page;
    });
    _restartAnimations();
  }

  void _nextPage() {
    _buttonController.forward().then((_) {
      _buttonController.reverse();
    });
    
    if (currentPage < onboardingData.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _getStarted();
    }
  }

  void _skipOnboarding() {
    _getStarted();
  }

  void _getStarted() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AuthScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background with gradient
          _buildBackground(),
          
          // Floating background elements
          _buildFloatingElements(),
          
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Skip button
                _buildSkipButton(),
                
                // PageView content
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: onboardingData.length,
                    itemBuilder: (context, index) {
                      return _buildOnboardingPage(onboardingData[index]);
                    },
                  ),
                ),
                
                // Bottom section with dots and navigation
                _buildBottomSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
        
        return AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradient,
          ),
        );
      },
    );
  }

  Widget _buildFloatingElements() {
    return AnimatedBuilder(
      animation: _floatingController,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final floatingColor = isDark ? Colors.white.withOpacity(0.1) : AppTheme.lightTextPrimary.withOpacity(0.1);
        final floatingColor2 = isDark ? Colors.white.withOpacity(0.15) : AppTheme.lightTextPrimary.withOpacity(0.15);
        
        return Stack(
          children: [
            Positioned(
              top: 100 + _floatingAnimation.value,
              right: 50,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: floatingColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              top: 200 - _floatingAnimation.value,
              left: 30,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: floatingColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Positioned(
              bottom: 300 + _floatingAnimation.value * 0.5,
              right: 80,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: floatingColor2,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSkipButton() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      child: Align(
        alignment: Alignment.topRight,
        child: TextButton(
          onPressed: _skipOnboarding,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingL,
              vertical: AppConstants.paddingS,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
          ),
          child: Builder(
            builder: (context) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
              final shadowColor = isDark ? Colors.black : Colors.black;
              
              return Text(
                'Skip',
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: shadowColor.withValues(alpha: 0.2),
                      offset: const Offset(0, 1),
                      blurRadius: 2,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOnboardingPage(OnboardingModel data) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ResponsiveUtils.getMaxWidth(context),
        ),
        child: Padding(
          padding: ResponsiveUtils.getResponsivePadding(context),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Illustration
              AnimatedBuilder(
                animation: Listenable.merge([_animationController, _pulseController]),
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value * _pulseAnimation.value,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildIllustration(data),
                    ),
                  );
                },
              ),
              
              SizedBox(height: ResponsiveUtils.getResponsivePaddingValue(context) * 2.5),
              
              // Title
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildTitle(data),
                    ),
                  );
                },
              ),
              
              SizedBox(height: AppConstants.paddingM),
              
              // Description
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildDescription(data),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration(OnboardingModel data) {
    final size = ResponsiveUtils.isMobile(context) ? 220.0 : 280.0;
    
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark ? Colors.white.withOpacity(0.15) : AppTheme.lightTextPrimary.withOpacity(0.15);
        final bgColor2 = isDark ? Colors.white.withOpacity(0.1) : AppTheme.lightTextPrimary.withOpacity(0.1);
        final shadowColor = isDark ? Colors.white.withOpacity(0.25) : AppTheme.lightTextPrimary.withOpacity(0.25);
        final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
        
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                bgColor,
                bgColor2,
              ],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 35,
                offset: const Offset(0, 15),
                spreadRadius: 5,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Background pattern
              CustomPaint(
                size: Size(size, size),
                painter: PatternPainter(
                  color: bgColor,
                ),
              ),
              
              // Main icon
              Center(
                child: Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [data.primaryColor, data.secondaryColor],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: data.primaryColor.withOpacity(0.4),
                        blurRadius: 25,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Icon(
                    data.icon,
                    size: size * 0.35,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTitle(OnboardingModel data) {
    final fontSize = ResponsiveUtils.getResponsiveFontSize(
      context,
      mobile: 30.0,
      tablet: 34.0,
      desktop: 38.0,
    );
    
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
        final shadowColor = isDark ? Colors.black : Colors.black;
        
        return Text(
          data.title,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: 0.5,
            shadows: [
              Shadow(
                color: shadowColor.withValues(alpha: 0.2),
                offset: const Offset(0, 2),
                blurRadius: 4,
              ),
            ],
          ),
          textAlign: TextAlign.center,
        );
      },
    );
  }

  Widget _buildDescription(OnboardingModel data) {
    final fontSize = ResponsiveUtils.getResponsiveFontSize(
      context,
      mobile: 17.0,
      tablet: 19.0,
      desktop: 21.0,
    );
    
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark ? Colors.white70 : AppTheme.lightTextSecondary;
        final shadowColor = isDark ? Colors.black : Colors.black;
        
        return Text(
          data.description,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w400,
            color: textColor,
            height: 1.6,
            shadows: [
              Shadow(
                color: shadowColor.withValues(alpha: 0.1),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          textAlign: TextAlign.center,
        );
      },
    );
  }

  Widget _buildBottomSection() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        children: [
          // Pagination dots
          _buildPaginationDots(),
          
          SizedBox(height: AppConstants.paddingXL),
          
          // Navigation button
          _buildNavigationButton(),
        ],
      ),
    );
  }

  Widget _buildPaginationDots() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final activeColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
        final inactiveColor = isDark ? Colors.white.withOpacity(0.4) : AppTheme.lightTextSecondary.withOpacity(0.4);
        
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            onboardingData.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: currentPage == index ? 30 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: currentPage == index
                    ? activeColor
                    : inactiveColor,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationButton() {
    final isLastPage = currentPage == onboardingData.length - 1;
    final buttonText = isLastPage ? 'Get Started' : 'Next';
    
    return ScaleTransition(
      scale: _buttonScaleAnimation,
      child: SizedBox(
        width: double.infinity,
        child: Builder(
          builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final buttonBgColor = isDark ? Colors.white : AppTheme.lightBackgroundColor;
            final buttonTextColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
            final shadowColor = isDark ? Colors.black : Colors.black;
            
            return ElevatedButton(
              onPressed: _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonBgColor,
                foregroundColor: buttonTextColor,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusL),
                ),
                elevation: 10,
                shadowColor: shadowColor.withOpacity(0.2),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(buttonText),
                  if (!isLastPage) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.arrow_forward, size: 22, color: buttonTextColor),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class PatternPainter extends CustomPainter {
  final Color color;

  PatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw concentric circles
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(
        center,
        radius * 0.2 * i,
        paint..color = color.withOpacity(0.15 / i),
      );
    }

    // Draw radial lines
    for (int i = 0; i < 12; i++) {
      final angle = (i * math.pi * 2) / 12;
      final start = Offset(
        center.dx + math.cos(angle) * radius * 0.2,
        center.dy + math.sin(angle) * radius * 0.2,
      );
      final end = Offset(
        center.dx + math.cos(angle) * radius * 0.8,
        center.dy + math.sin(angle) * radius * 0.8,
      );
      
      canvas.drawLine(
        start,
        end,
        paint..color = color.withOpacity(0.08),
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}