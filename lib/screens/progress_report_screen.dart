import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import '../theme/app_theme.dart';
import '../constants/app_constants.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../widgets/glass_container.dart';
import '../screens/home_dashboard.dart';
import '../services/ai_question_service.dart';

class ProgressReportScreen extends StatefulWidget {
  const ProgressReportScreen({super.key});

  @override
  State<ProgressReportScreen> createState() => _ProgressReportScreenState();
}

class _ProgressReportScreenState extends State<ProgressReportScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _chartAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _chartAnimation;

  // Real data from the server
  List<Map<String, dynamic>> _weeklyScores = [];
  List<Map<String, dynamic>> _sessionHistory = [];
  int _currentStreak = 0;
  double _averageScore = 0.0;
  int _totalSessions = 0;
  bool _isLoading = true;
  List<String> _improvementTips = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _chartAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _chartAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _chartAnimationController,
      curve: Curves.easeInOut,
    ));

    _loadProgressData();
    _animationController.forward();
    _chartAnimationController.forward();
  }

  Future<void> _loadProgressData() async {
    try {
      final progressData = await AIQuestionService.getProgress();
      
      if (mounted) {
        setState(() {
          // Process weekly scores from recent attempts
          _weeklyScores = _processWeeklyScores(progressData['recent_attempts'] as List? ?? []);
          
          // Process session history
          _sessionHistory = _processSessionHistory(progressData['recent_attempts'] as List? ?? []);
          
          // Calculate average score from processed weekly scores (includes real analysis)
          final weeklyScoresList = _weeklyScores.map((e) => e['score'] as double).where((s) => s > 0).toList();
          if (weeklyScoresList.isNotEmpty) {
            _averageScore = weeklyScoresList.reduce((a, b) => a + b) / weeklyScoresList.length;
          } else {
            _averageScore = double.tryParse(progressData['average_score'].toString()) ?? 0.0;
          }
          
          _totalSessions = progressData['total_sessions'] as int? ?? 0;
          _currentStreak = _calculateCurrentStreak(progressData['recent_attempts'] as List? ?? []);
          _improvementTips = List<String>.from(progressData['improvement_tips'] as List? ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _processWeeklyScores(List<dynamic> attempts) {
    // Group attempts by week and calculate average scores using real analysis data
    final scores = <Map<String, dynamic>>[];
    
    if (attempts.isEmpty) {
      return [
        {'week': 'Week 1', 'score': 0.0},
        {'week': 'Week 2', 'score': 0.0},
        {'week': 'Week 3', 'score': 0.0},
        {'week': 'Week 4', 'score': 0.0},
        {'week': 'Week 5', 'score': 0.0},
        {'week': 'Week 6', 'score': 0.0},
        {'week': 'Week 7', 'score': 0.0},
      ];
    }
    
    // Process last 7 attempts with real analysis data
    for (int i = 0; i < attempts.length && i < 7; i++) {
      final attempt = attempts[i];
      double calculatedScore = attempt['score'] as double? ?? 0.0;
      
      // Use combined metrics if available (new structure)
      final combinedMetrics = attempt['combinedMetrics'] as Map<String, dynamic>?;
      if (combinedMetrics != null) {
        final confidenceScore = (combinedMetrics['confidence_score'] as num?)?.toDouble();
        if (confidenceScore != null && confidenceScore > 0) {
          calculatedScore = confidenceScore * 100; // Convert 0-1 to 0-100
        }
      }
      
      // Enhance with video/audio analysis
      final videoAnalysis = attempt['videoAnalysis'] as Map<String, dynamic>?;
      final audioAnalysis = attempt['audioAnalysis'] as Map<String, dynamic>?;
      
      if (videoAnalysis != null && videoAnalysis.isNotEmpty) {
        final videoScores = [
          videoAnalysis['eye_contact_score'],
          videoAnalysis['posture_score'],
          videoAnalysis['head_pose_score'],
        ].whereType<num>().map((e) => e.toDouble()).toList();
        
        if (videoScores.isNotEmpty) {
          final videoAvg = (videoScores.reduce((a, b) => a + b) / videoScores.length) * 100;
          calculatedScore = (calculatedScore * 0.6 + videoAvg * 0.4);
        }
      }
      
      if (audioAnalysis != null && audioAnalysis.isNotEmpty) {
        final audioOverall = (audioAnalysis['overall_score'] as num?)?.toDouble();
        if (audioOverall != null && audioOverall > 0) {
          final audioScore = audioOverall * 100;
          calculatedScore = (calculatedScore * 0.7 + audioScore * 0.3);
        }
      }
      
      scores.add({
        'week': 'Week ${i + 1}',
        'score': calculatedScore.clamp(0.0, 100.0),
      });
    }
    
    // Fill remaining weeks with 0 if less than 7 attempts
    while (scores.length < 7) {
      scores.add({
        'week': 'Week ${scores.length + 1}',
        'score': 0.0,
      });
    }
    
    return scores;
  }

  List<Map<String, dynamic>> _processSessionHistory(List<dynamic> attempts) {
    final history = <Map<String, dynamic>>[];
    
    for (var attempt in attempts) {
      // Calculate score from combined metrics if available
      double finalScore = attempt['score'] as double? ?? 0.0;
      
      // Try to get from combined metrics (new structure)
      final combinedMetrics = attempt['combinedMetrics'] as Map<String, dynamic>?;
      if (combinedMetrics != null) {
        final confidenceScore = (combinedMetrics['confidence_score'] as num?)?.toDouble();
        if (confidenceScore != null && confidenceScore > 0) {
          finalScore = confidenceScore * 100; // Convert 0-1 to 0-100
        }
      }
      
      // Extract video/audio analysis if available
      final videoAnalysis = attempt['videoAnalysis'] as Map<String, dynamic>?;
      final audioAnalysis = attempt['audioAnalysis'] as Map<String, dynamic>?;
      
      // Calculate average from video metrics if available
      if (videoAnalysis != null && videoAnalysis.isNotEmpty) {
        final videoScores = [
          videoAnalysis['eye_contact_score'],
          videoAnalysis['posture_score'],
          videoAnalysis['head_pose_score'],
          videoAnalysis['smile_score'],
        ].whereType<num>().map((e) => e.toDouble()).toList();
        
        if (videoScores.isNotEmpty) {
          final videoAvg = (videoScores.reduce((a, b) => a + b) / videoScores.length) * 100;
          // Blend with existing score
          finalScore = (finalScore * 0.6 + videoAvg * 0.4);
        }
      }
      
      // Calculate average from audio metrics if available
      if (audioAnalysis != null && audioAnalysis.isNotEmpty) {
        final audioOverall = (audioAnalysis['overall_score'] as num?)?.toDouble();
        if (audioOverall != null && audioOverall > 0) {
          final audioScore = audioOverall * 100;
          // Blend with existing score
          finalScore = (finalScore * 0.7 + audioScore * 0.3);
        }
      }
      
      // Determine interview mode from attempt data
      String mode = attempt['interview_type'] as String? ?? 'Practice';
      if (videoAnalysis != null && videoAnalysis.isNotEmpty) {
        mode = 'Video Interview';
      } else if (audioAnalysis != null && audioAnalysis.isNotEmpty) {
        mode = 'Voice Interview';
      }
      
      history.add({
        'date': _formatDate(attempt['timestamp'] as String? ?? ''),
        'mode': mode,
        'score': finalScore.clamp(0.0, 100.0),
        'duration': 'N/A',
        'hasVideo': videoAnalysis != null && videoAnalysis.isNotEmpty,
        'hasAudio': audioAnalysis != null && audioAnalysis.isNotEmpty,
        'videoMetrics': videoAnalysis,
        'audioMetrics': audioAnalysis,
      });
    }
    
    return history;
  }

  String _formatDate(String timestamp) {
    if (timestamp.isEmpty) return 'Unknown';
    
    try {
      final date = DateTime.parse(timestamp);
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp;
    }
  }

  int _calculateCurrentStreak(List<dynamic> attempts) {
    if (attempts.isEmpty) return 0;
    
    int streak = 0;
    final now = DateTime.now();
    
    // Sort attempts by timestamp (newest first)
    final sortedAttempts = List<Map<String, dynamic>>.from(attempts)
      ..sort((a, b) => (b['timestamp'] as String).compareTo(a['timestamp'] as String));
    
    for (var attempt in sortedAttempts) {
      try {
        final attemptDate = DateTime.parse(attempt['timestamp'] as String);
        final daysDifference = now.difference(attemptDate).inDays;
        
        // If attempt was within the last consecutive days, increment streak
        if (daysDifference <= streak) {
          streak = daysDifference + 1;
        } else if (daysDifference == 0 || daysDifference == 1) {
          // If today or yesterday, start or continue streak
          streak = streak == 0 ? 1 : streak + 1;
        } else {
          // Break in streak
          break;
        }
      } catch (e) {
        // Skip invalid dates
        continue;
      }
    }
    
    return streak;
  }

  String _formatScore(double score) {
    if (score.isNaN || score.isInfinite) return '0.0';
    return score.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _chartAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradient,
        ),
        child: SafeArea(
          child: _isLoading
              ? _buildLoadingState()
              : Column(
                  children: [
                    _buildAppBar(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: ResponsiveUtils.getResponsivePadding(context),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildHeader(),
                                SizedBox(height: AppConstants.paddingXL),
                                _buildStatsCards(),
                                SizedBox(height: AppConstants.paddingXXXL),
                                _buildProgressChart(),
                                SizedBox(height: AppConstants.paddingXXXL),
                                _buildSessionHistory(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
        final textColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
        
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: primaryColor,
              ),
              SizedBox(height: AppConstants.paddingM),
              Text(
                'Loading progress data...',
                style: TextStyle(
                  fontSize: 16,
                  color: textColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBar() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
        final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
        final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
        final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
        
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
              GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  RouteTransitions.fadeScaleRoute(const HomeDashboard()),
                ),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: surfaceColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    border: Border.all(color: borderColor.withOpacity(0.3)),
                  ),
                  child: Icon(
                    Symbols.arrow_back,
                    color: iconColor,
                    size: 22,
                  ),
                ),
              ),
              SizedBox(width: AppConstants.paddingM),
              Expanded(
                child: Text(
                  'Progress Report',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(width: 44)
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
        final textColor = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
        final textSecondaryColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
        
        return GlassContainer(
          padding: const EdgeInsets.all(AppConstants.paddingL),
          isStrong: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Symbols.trending_up,
                    color: primaryColor,
                    size: 26,
                  ),
                  SizedBox(width: AppConstants.paddingS),
                  Text(
                    'Your Progress',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingM,
                      vertical: AppConstants.paddingXS,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Symbols.workspace_premium,
                          color: primaryColor,
                          size: 18,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Pro',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppConstants.paddingM),
              Text(
                'Track your interview preparation journey and see how you\'re improving over time.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: textSecondaryColor,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatsCards() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
        final textColor = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
        final textSecondaryColor = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
        
        return Row(
          children: [
            Expanded(
              child: GlassContainer(
                padding: const EdgeInsets.all(AppConstants.paddingL),
                isStrong: true,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppConstants.paddingM),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Icon(
                        Symbols.emoji_events,
                        color: primaryColor,
                        size: 28,
                      ),
                    ),
                    SizedBox(height: AppConstants.paddingM),
                    Text(
                      '$_currentStreak',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'Day Streak',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: AppConstants.paddingM),
            Expanded(
              child: GlassContainer(
                padding: const EdgeInsets.all(AppConstants.paddingL),
                isStrong: true,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppConstants.paddingM),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Icon(
                        Symbols.check_circle,
                        color: AppTheme.successColor, // Success color is consistent across themes
                        size: 28,
                      ),
                    ),
                    SizedBox(height: AppConstants.paddingM),
                    Text(
                      '$_totalSessions',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'Sessions',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: AppConstants.paddingM),
            Expanded(
              child: GlassContainer(
                padding: const EdgeInsets.all(AppConstants.paddingL),
                isStrong: true,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppConstants.paddingM),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Icon(
                        Symbols.star,
                        color: primaryColor,
                        size: 28,
                      ),
                    ),
                    SizedBox(height: AppConstants.paddingM),
                    Text(
                      _formatScore(_averageScore),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'Avg Score',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProgressChart() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Weekly Progress',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.bar_chart,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          SizedBox(height: AppConstants.paddingL),
          SizedBox(
            height: 200,
            child: AnimatedBuilder(
              animation: _chartAnimationController,
              builder: (context, child) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
            return CustomPaint(
                  size: const Size(double.infinity, 200),
                  painter: ProgressChartPainter(
                    data: _weeklyScores,
                    animationValue: _chartAnimation.value,
                    isDark: isDark,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionHistory() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Recent Sessions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.history,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          SizedBox(height: AppConstants.paddingL),
          _sessionHistory.isEmpty
              ? Center(
                  child: Text(
                    'No session history yet. Complete your first interview!',
                    style: TextStyle(
                      fontSize: 16,
                      color: textSecondary,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _sessionHistory.length,
                  separatorBuilder: (context, index) => SizedBox(height: AppConstants.paddingM),
                  itemBuilder: (context, index) {
                    final session = _sessionHistory[index];
                    final hasVideo = session['hasVideo'] as bool? ?? false;
                    final hasAudio = session['hasAudio'] as bool? ?? false;
                    final videoMetrics = session['videoMetrics'] as Map<String, dynamic>?;
                    final audioMetrics = session['audioMetrics'] as Map<String, dynamic>?;
                    
                    return Container(
                      padding: const EdgeInsets.all(AppConstants.paddingM),
                      decoration: BoxDecoration(
                        color: isDark 
                            ? surfaceColor 
                            : AppTheme.lightCardColor,
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(AppConstants.radiusRound),
                                ),
                                child: Icon(
                                  hasVideo ? Symbols.videocam : Symbols.mic,
                                  color: primaryColor,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: AppConstants.paddingM),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session['mode'],
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                    Text(
                                      session['date'],
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${(session['score'] as double).toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: primaryColor,
                                    ),
                                  ),
                                  Text(
                                    session['duration'],
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          // Show analysis metrics if available
                          if (hasVideo || hasAudio) ...[
                            const SizedBox(height: AppConstants.paddingM),
                            Container(
                              padding: const EdgeInsets.all(AppConstants.paddingS),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(AppConstants.radiusS),
                              ),
                              child: Row(
                                children: [
                                  if (hasVideo) ...[
                                    Icon(Symbols.remove_red_eye, size: 16, color: primaryColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Eye: ${((videoMetrics?['eye_contact_score'] ?? 0.0) * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: AppConstants.paddingS),
                                    Icon(Symbols.straighten, size: 16, color: primaryColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Posture: ${((videoMetrics?['posture_score'] ?? 0.0) * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                  if (hasAudio) ...[
                                    if (hasVideo) const SizedBox(width: AppConstants.paddingS),
                                    Icon(Symbols.volume_up, size: 16, color: AppTheme.infoColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Clarity: ${((1.0 - (audioMetrics?['silence_percentage'] ?? 0.0)) * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: AppConstants.paddingS),
                                    Icon(Symbols.speed, size: 16, color: AppTheme.infoColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${(audioMetrics?['speech_rate'] ?? 0.0).toStringAsFixed(0)} WPM',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

class ProgressChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final double animationValue;
  final bool isDark;

  ProgressChartPainter({
    required this.data, 
    required this.animationValue,
    this.isDark = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    final paint = Paint()
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    // Calculate chart dimensions
    final chartWidth = size.width - 40;
    final chartHeight = size.height - 40;
    final stepX = chartWidth / (data.length - 1);
    final maxValue = data.map((e) => e['score'] as double).reduce((a, b) => a > b ? a : b);
    final minValue = data.map((e) => e['score'] as double).reduce((a, b) => a < b ? a : b);
    final valueRange = maxValue - minValue > 0 ? maxValue - minValue : 1;

    // Draw grid lines
    paint.color = textSecondary.withOpacity(0.3);
    for (int i = 0; i <= 4; i++) {
      final y = 20 + (chartHeight / 4) * i;
      canvas.drawLine(Offset(20, y), Offset(size.width - 20, y), paint);
    }

    // Draw chart line
    paint.color = primaryColor;
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;

    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final score = data[i]['score'] as double;
      final x = 20 + stepX * i;
      final y = 20 + chartHeight - (chartHeight * (score - minValue) / valueRange) * animationValue;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      // Draw data points
      final pointPaint = Paint()
        ..color = primaryColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), 5, pointPaint);

      // Draw point labels
      textPainter.text = TextSpan(
        text: '${score.toInt()}',
        style: TextStyle(
          color: textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, y - 25));
    }

    canvas.drawPath(path, paint);

    // Draw x-axis labels
    for (int i = 0; i < data.length; i++) {
      final x = 20 + stepX * i;
      textPainter.text = TextSpan(
        text: data[i]['week'],
        style: TextStyle(
          color: textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, size.height - 20));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}