import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../services/auth_service.dart';
import '../services/ai_question_service.dart';
import '../models/user_model.dart';
import '../widgets/glass_container.dart';
import 'mode_selection_screen.dart';
import 'progress_report_screen.dart';
import 'settings_screen.dart';
import 'english_coach_screen.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  UserModel? _currentUser;
  int _currentIndex = 0;
  Map<String, dynamic>? _progressData;
  bool _loadingProgress = true;
  bool _showConfetti = false;

  late AnimationController _animationController;
  late AnimationController _cardAnimationController;
  late AnimationController _confettiController;
  late AnimationController _buttonController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _cardScaleAnimation;
  late Animation<double> _confettiAnimation;
  late Animation<double> _buttonScaleAnimation;

  @override
  void initState() {
    super.initState();
    _currentUser = _authService.currentUser;
    _initializeAnimations();
    _startAnimations();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final progress = await AIQuestionService.getProgress();
      if (mounted) {
        setState(() {
          _progressData = progress;
          _loadingProgress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingProgress = false;
        });
      }
    }
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _cardAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _cardScaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _cardAnimationController,
      curve: Curves.elasticOut,
    ));

    _confettiAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _confettiController,
      curve: Curves.elasticOut,
    ));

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
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _cardAnimationController.forward();
      }
    });
    
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _progressData != null) {
        // Parse the average score properly to handle both String and num types
        final avgScoreObj = _progressData?['average_score'];
        double avgScore = 0.0;
        
        if (avgScoreObj is num) {
          avgScore = avgScoreObj.toDouble();
        } else if (avgScoreObj is String) {
          avgScore = double.tryParse(avgScoreObj) ?? 0.0;
        }
        
        if (avgScore > 80) {
          _showConfettiAnimation();
        }
      }
    });
  }

  void _showConfettiAnimation() {
    setState(() {
      _showConfetti = true;
    });
    _confettiController.forward();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _confettiController.reverse();
        setState(() {
          _showConfetti = false;
        });
      }
    });
  }

  String _formatScore(dynamic score) {
    if (score == null) return '0.0';
    
    if (score is num) {
      return score.toStringAsFixed(1);
    } else if (score is String) {
      final parsed = double.tryParse(score);
      return parsed != null ? parsed.toStringAsFixed(1) : '0.0';
    }
    
    return '0.0';
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cardAnimationController.dispose();
    _confettiController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/',
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error signing out: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _onCardTap(String feature) {
    _buttonController.forward().then((_) {
      _buttonController.reverse();
    });
    
    if (feature == 'Mock Interview') {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(const ModeSelectionScreen()),
      );
    } else if (feature == 'Progress Report') {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(const ProgressReportScreen()),
      );
    } else if (feature == 'Settings') {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(const SettingsScreen()),
      );
    } else if (feature == 'English Coach') {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(EnglishCoachScreen()),
      );
    } else {
      // For any other unimplemented features
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$feature feature coming soon!'),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _onBottomNavTap(int index) {
    setState(() { _currentIndex = index; });
    if (index == 0) return; // Home
    if (index == 1) {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(const ProgressReportScreen()),
      );
      return;
    }
    if (index == 2) {
      Navigator.push(
        context,
        RouteTransitions.fadeScaleRoute(const SettingsScreen()),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBody() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: isDark 
          ? AppTheme.primaryGradient 
          : AppTheme.lightPrimaryGradient,
      ),
      child: SafeArea(
        child: Column(
          children: [
            // App Bar
            _buildAppBar(),
            
            // Main Content
            Expanded(
              child: _buildMainContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingXL,
        vertical: AppConstants.paddingL,
      ),
      decoration: BoxDecoration(
        color: surfaceColor.withOpacity(0.3),
        border: Border(
          bottom: BorderSide(
            color: borderColor.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Logo and title
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: isDark ? AppTheme.blueGlowGradient : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.lightPrimaryColor, AppTheme.lightSecondaryColor],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor).withOpacity(0.5),
                      blurRadius: 15,
                      spreadRadius: 1,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.psychology,
                  size: 28,
                  color: textColor,
                ),
              ),
              const SizedBox(width: AppConstants.paddingM),
              Text(
                AppConstants.appName,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          
          const Spacer(),
          
          // Notification icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: surfaceColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
              border: Border.all(
                color: borderColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              icon: Icon(
                Symbols.notifications,
                color: textColor,
                size: 22,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Notifications coming soon!'),
                    backgroundColor: isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(width: AppConstants.paddingM),
          
          // User avatar
          GestureDetector(
            onTap: _signOut,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: isDark ? AppTheme.blueGlowGradient : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.lightPrimaryColor, AppTheme.lightSecondaryColor],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _currentUser?.displayName?.isNotEmpty == true 
                    ? _currentUser!.displayName![0].toUpperCase() 
                    : _currentUser?.email?.isNotEmpty == true
                      ? _currentUser!.email![0].toUpperCase()
                      : 'U',
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingXL,
                vertical: AppConstants.paddingL,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome message with glass effect
                  _buildWelcomeMessage(),
                  
                  const SizedBox(height: AppConstants.paddingXXL),
                  
                  // Quick stats with glass effect
                  _buildQuickStats(),
                  
                  const SizedBox(height: AppConstants.paddingXXL),
                  
                  // Feature cards
                  _buildFeatureCards(),
                  
                  const SizedBox(height: AppConstants.paddingXL),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeMessage() {
    final userName = _currentUser?.displayName ?? _currentUser?.email ?? 'there';
    final greeting = _getGreeting();
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingXXL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppConstants.paddingS),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
                child: Icon(
                  _getGreetingIcon(),
                  color: AppTheme.primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppConstants.paddingM),
              Text(
                greeting,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppConstants.paddingL),
          
          Text(
            'Hi $userName! 👋',
            style: TextStyle(
              fontSize: ResponsiveUtils.getResponsiveFontSize(
                context,
                mobile: 32.0,
                tablet: 36.0,
                desktop: 40.0,
              ),
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          
          const SizedBox(height: AppConstants.paddingM),
          
          Text(
            _currentUser?.role.displayName != null
              ? 'Ready to practice for ${_currentUser!.role.displayName} interviews?'
              : 'Ready to practice today?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
              height: 1.6,
            ),
          ),
          
          if (_currentUser?.role.displayName != null) ...[
            const SizedBox(height: AppConstants.paddingL),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingL,
                vertical: AppConstants.paddingM,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withOpacity(0.2),
                    AppTheme.secondaryColor.withOpacity(0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppConstants.radiusL),
                border: Border.all(
                  color: AppTheme.primaryColor.withOpacity(0.4),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withOpacity(0.6),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppConstants.paddingM),
                  Text(
                    _currentUser!.role.displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingXXL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Quick Stats',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(AppConstants.paddingS),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
                child: Icon(
                  Icons.auto_graph,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppConstants.paddingXXL),
          
          _loadingProgress
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppConstants.paddingXXL),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        icon: Symbols.video_library,
                        value: _progressData?['total_sessions']?.toString() ?? '0',
                        label: 'Total Sessions',
                        color: AppTheme.warningColor,
                        trend: _progressData?['session_trend'] ?? 'stable',
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingL),
                    Expanded(
                      child: _buildStatItem(
                        icon: Icons.check_circle,
                        value: _progressData?['total_attempts']?.toString() ?? '0',
                        label: 'Attempts',
                        color: AppTheme.successColor,
                        trend: _progressData?['attempt_trend'] ?? 'stable',
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingL),
                    Expanded(
                      child: _buildStatItem(
                        icon: Symbols.trending_up,
                        value: _formatScore(_progressData?['average_score']),
                        label: 'Avg Score',
                        color: AppTheme.primaryColor,
                        trend: _progressData?['score_trend'] ?? 'stable',
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    String trend = 'stable',
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondaryColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    IconData trendIcon;
    Color trendColor;
    
    switch (trend) {
      case 'up':
        trendIcon = Icons.trending_up;
        trendColor = AppTheme.successColor;
        break;
      case 'down':
        trendIcon = Icons.trending_down;
        trendColor = AppTheme.errorColor;
        break;
      default:
        trendIcon = Icons.trending_flat;
        trendColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    }
    
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(
                icon,
                color: color,
                size: 28,
              ),
            ),
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: trendColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: trendColor.withOpacity(0.4),
                    width: 1,
                  ),
                ),
                child: Icon(
                  trendIcon,
                  color: trendColor,
                  size: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.paddingL),
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppConstants.paddingXS),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textSecondaryColor,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildFeatureCards() {
    return AnimatedBuilder(
      animation: _cardAnimationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _cardScaleAnimation.value,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(
                builder: (context) {
                  final isDark = Theme.of(context).brightness == Brightness.dark;
                  final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
                  final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
                  final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
                  final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
                  final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
                  
                  return Row(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Practice Modules',
                          style: TextStyle(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              mobile: 24.0,
                              tablet: 28.0,
                              desktop: 32.0,
                            ),
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                            letterSpacing: -0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppConstants.paddingL),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingM,
                          vertical: AppConstants.paddingS,
                        ),
                        decoration: BoxDecoration(
                          color: isDark 
                              ? surfaceColor.withOpacity(0.3) 
                              : AppTheme.lightCardColor,
                          borderRadius: BorderRadius.circular(AppConstants.radiusL),
                          border: Border.all(
                            color: borderColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Symbols.workspace_premium,
                              color: primaryColor,
                              size: 18,
                            ),
                            const SizedBox(width: AppConstants.paddingXS),
                            Text(
                              '4 Modules',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              
              const SizedBox(height: AppConstants.paddingXXL),
              
              // Feature cards grid with glass effect
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: ResponsiveUtils.isMobile(context) ? 2 : 3,
                crossAxisSpacing: AppConstants.paddingL,
                mainAxisSpacing: AppConstants.paddingL,
                childAspectRatio: ResponsiveUtils.isMobile(context) ? 0.9 : 1.0,
                children: [
                  _buildFeatureCard(
                    title: 'Mock Interview',
                    subtitle: 'AI-powered practice',
                    icon: Symbols.psychology,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                    ),
                    onTap: () => _onCardTap('Mock Interview'),
                  ),
                  _buildFeatureCard(
                    title: 'English Coach',
                    subtitle: 'Language learning',
                    icon: Symbols.language,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF59E0B), Color(0xFFDC2626)],
                    ),
                    onTap: () => _onCardTap('English Coach'),
                  ),
                  _buildFeatureCard(
                    title: 'Progress Report',
                    subtitle: 'Track improvement',
                    icon: Symbols.bar_chart,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
                    ),
                    onTap: () => _onCardTap('Progress Report'),
                  ),
                  _buildFeatureCard(
                    title: 'Settings',
                    subtitle: 'Personalize experience',
                    icon: Symbols.settings,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0EA5E9), Color(0xFF3B82F6)],
                    ),
                    onTap: () => _onCardTap('Settings'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return ScaleTransition(
      scale: _buttonScaleAnimation,
      child: GlassContainer(
        padding: const EdgeInsets.all(AppConstants.paddingXL),
        isStrong: true,
        onTap: onTap,
        isAnimated: true,
        borderRadius: BorderRadius.circular(AppConstants.radiusXL),
        child: Builder(
          builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
            final textSecondaryColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
            
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon with glow effect
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                    boxShadow: [
                      BoxShadow(
                        color: gradient.colors[0].withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 2,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: textColor,
                    size: 32,
                  ),
                ),
                
                const SizedBox(height: AppConstants.paddingM),
                
                // Title
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: AppConstants.paddingXS),
                
                // Subtitle - keep max two lines without flex constraints
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textSecondaryColor,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final textSecondaryColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return Container(
      decoration: BoxDecoration(
        gradient: isDark 
          ? AppTheme.primaryGradient 
          : AppTheme.lightPrimaryGradient,
        boxShadow: [
          BoxShadow(
            color: isDark 
                ? Colors.black.withOpacity(0.3) 
                : AppTheme.lightTextPrimary.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: borderColor.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingXL,
            vertical: AppConstants.paddingM,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBottomNavItem(
                icon: Icons.home,
                label: 'Home',
                index: 0,
                isDark: isDark,
                primaryColor: primaryColor,
                textSecondaryColor: textSecondaryColor,
                surfaceColor: surfaceColor,
              ),
              _buildBottomNavItem(
                icon: Icons.history,
                label: 'Sessions',
                index: 1,
                isDark: isDark,
                primaryColor: primaryColor,
                textSecondaryColor: textSecondaryColor,
                surfaceColor: surfaceColor,
              ),
              _buildBottomNavItem(
                icon: Icons.person,
                label: 'Profile',
                index: 2,
                isDark: isDark,
                primaryColor: primaryColor,
                textSecondaryColor: textSecondaryColor,
                surfaceColor: surfaceColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required IconData icon,
    required String label,
    required int index,
    bool isDark = true,
    Color? primaryColor,
    Color? textSecondaryColor,
    Color? surfaceColor,
  }) {
    final isSelected = _currentIndex == index;
    final selectedColor = primaryColor ?? (isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor);
    final unselectedColor = textSecondaryColor ?? (isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary);
    final bgColor = surfaceColor ?? (isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor);
    
    return GestureDetector(
      onTap: () => _onBottomNavTap(index),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingL,
          vertical: AppConstants.paddingM,
        ),
        decoration: BoxDecoration(
          color: isSelected 
              ? bgColor.withOpacity(0.4) 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
          border: isSelected
              ? Border.all(
                  color: selectedColor.withOpacity(0.3),
                  width: 1.5,
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected 
                  ? selectedColor 
                  : unselectedColor,
              size: 24,
            ),
            const SizedBox(height: AppConstants.paddingXS),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected 
                    ? selectedColor 
                    : unselectedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  IconData _getGreetingIcon() {
    final hour = DateTime.now().hour;
    if (hour < 12) return Icons.wb_sunny;
    if (hour < 17) return Icons.wb_sunny_outlined;
    return Icons.nightlight;
  }
}