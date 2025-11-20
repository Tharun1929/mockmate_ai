import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../widgets/glass_container.dart';
import '../models/interview_models.dart';
import '../services/ai_question_service.dart';
import 'home_dashboard.dart';
import 'mode_selection_screen.dart';

class FeedbackScreen extends StatefulWidget {
  final InterviewConfig config;
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>>? answersAndEvaluations;

  const FeedbackScreen({
    super.key,
    required this.config,
    required this.score,
    required this.totalQuestions,
    this.answersAndEvaluations,
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _scoreAnimationController;
  late AnimationController _buttonController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scoreAnimation;
  late Animation<double> _buttonScaleAnimation;

  Map<String, dynamic>? _progressData;
  List<String> _tips = [];
  bool _loadingTips = true;
  List<String> _combinedTips = [];

  // Helper function to safely convert dynamic to List<String>
  List<String> _safeStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String) {
      // If it's a string, split by newlines or return as single item
      if (value.contains('\n')) {
        return value.split('\n').where((s) => s.trim().isNotEmpty).toList();
      }
      return [value];
    }
    return [];
  }

  static const List<String> _fallbackTips = [
    'Practice speaking more slowly and clearly to improve your fluency score.',
    'Use more specific examples from your experience to demonstrate confidence.',
    'Structure your answers with a clear beginning, middle, and end for better clarity.',
    'Focus on connecting your responses directly to the job requirements for better relevance.',
  ];

  Map<String, double> get _scores {
    final metrics = _buildMetricScores();
    return {
      'Overall': _overallScorePercent,
      ...metrics,
    };
  }

  // Get real answers from the interview session
  List<Map<String, dynamic>> get _realAnswers {
    if (widget.answersAndEvaluations != null && widget.answersAndEvaluations!.isNotEmpty) {
      return widget.answersAndEvaluations!;
    }
    return [];
  }

  double get _overallScorePercent {
    final sessionScore = _calculateSessionAverage();
    if (sessionScore != null) {
      return (sessionScore * 10).clamp(0, 100);
    }
    if (widget.score > 0) {
      return widget.score.toDouble().clamp(0, 100);
    }
    final progressScore = _progressAverageScorePercent;
    if (progressScore != null) return progressScore;
    return 0;
  }

  double? get _progressAverageScorePercent {
    final raw = double.tryParse(_progressData?['average_score']?.toString() ?? '');
    if (raw == null) return null;
    if (raw > 100) return raw.clamp(0, 100);
    if (raw > 10) return raw.clamp(0, 100);
    return (raw * 10).clamp(0, 100);
  }

  double? _calculateSessionAverage() {
    if (_realAnswers.isEmpty) return null;
    double total = 0;
    int count = 0;
    for (final evaluation in _realAnswers) {
      final score = (evaluation['score'] as num?)?.toDouble();
      if (score == null) continue;
      total += score;
      count++;
    }
    if (count == 0) return null;
    return total / count;
  }

  Map<String, double> _buildMetricScores() {
    final buckets = <String, List<double>>{
      'Fluency': [],
      'Confidence': [],
      'Clarity': [],
      'Relevance': [],
    };

    for (final evaluation in _realAnswers) {
      // Extract from combined metrics if available
      final combinedMetrics = evaluation['combinedMetrics'] as Map<String, dynamic>?;
      if (combinedMetrics != null) {
        final confidenceScore = (combinedMetrics['confidence_score'] as num?)?.toDouble() ?? 0.0;
        if (confidenceScore > 0) {
          // Use combined metrics to derive individual scores
          final videoAnalysis = evaluation['videoAnalysis'] as Map<String, dynamic>?;
          final audioAnalysis = evaluation['audioAnalysis'] as Map<String, dynamic>?;
          
          // Fluency from audio
          if (audioAnalysis != null) {
            final speechRate = (audioAnalysis['speech_rate'] as num?)?.toDouble() ?? 0.0;
            final silence = (audioAnalysis['silence_percentage'] as num?)?.toDouble() ?? 0.0;
            final fluency = ((1.0 - silence) * 0.6 + (speechRate / 200.0).clamp(0.0, 1.0) * 0.4) * 10;
            buckets['Fluency']!.add(fluency.clamp(0, 10));
          }
          
          // Confidence from video
          if (videoAnalysis != null) {
            final eyeContact = (videoAnalysis['eye_contact_score'] as num?)?.toDouble() ?? 0.0;
            final posture = (videoAnalysis['posture_score'] as num?)?.toDouble() ?? 0.0;
            final confidence = ((eyeContact + posture) / 2.0) * 10;
            buckets['Confidence']!.add(confidence.clamp(0, 10));
          }
          
          // Clarity from audio
          if (audioAnalysis != null) {
            final volume = (audioAnalysis['rms_volume'] as num?)?.toDouble() ?? 0.0;
            final clarity = volume * 10;
            buckets['Clarity']!.add(clarity.clamp(0, 10));
          }
          
          // Relevance from LLM score
          final llmScore = ((evaluation['score'] as num?)?.toDouble() ?? 0.0);
          buckets['Relevance']!.add(llmScore.clamp(0, 10));
        }
      }
      
      // Fallback to old method if no combined metrics
      if (buckets.values.every((list) => list.isEmpty)) {
        bool foundMetric = false;
        buckets.forEach((metric, list) {
          final value = _extractMetricScore(evaluation, metric);
          if (value != null) {
            list.add(value.clamp(0, 10));
            foundMetric = true;
          }
        });

        if (!foundMetric) {
          final base = ((evaluation['score'] as num?)?.toDouble() ?? 0).clamp(0, 10);
          buckets['Fluency']!.add((base * 0.95).clamp(0, 10));
          buckets['Confidence']!.add((base * 0.9).clamp(0, 10));
          buckets['Clarity']!.add((base * 0.92).clamp(0, 10));
          buckets['Relevance']!.add((base * 0.88).clamp(0, 10));
        }
      }
    }

    final fallback = ((_overallScorePercent / 10).clamp(0, 10));
    return buckets.map((key, values) {
      final score = values.isNotEmpty
          ? values.reduce((a, b) => a + b) / values.length
          : fallback;
      return MapEntry(key, double.parse(score.toStringAsFixed(1)));
    });
  }

  double? _extractMetricScore(Map<String, dynamic> evaluation, String metric) {
    const metricAliases = {
      'Fluency': ['fluency', 'communication', 'delivery'],
      'Confidence': ['confidence', 'self_assurance', 'poise'],
      'Clarity': ['clarity', 'structure', 'coherence'],
      'Relevance': ['relevance', 'content', 'accuracy'],
    };

    final aliases = metricAliases[metric] ?? [metric.toLowerCase()];
    final candidateMaps = <Map<String, dynamic>>[];
    void addMap(dynamic value) {
      if (value is Map<String, dynamic>) {
        candidateMaps.add(value);
      }
    }

    addMap(evaluation);
    addMap(evaluation['metrics']);
    addMap(evaluation['analysis']);
    addMap(evaluation['rubric_scores']);
    addMap(evaluation['scores']);

    dynamic lookupValue(String alias) {
      final normalized = alias.toLowerCase().replaceAll(' ', '').replaceAll('_', '');
      for (final map in candidateMaps) {
        for (final entry in map.entries) {
          final key = entry.key.toString().toLowerCase().replaceAll(' ', '').replaceAll('_', '');
          if (key.contains(normalized)) {
            return entry.value;
          }
        }
        final variations = [
          alias,
          alias.replaceAll(' ', '_'),
          '${alias}_score',
          '${alias}Score',
        ];
        for (final variation in variations) {
          if (map.containsKey(variation)) {
            return map[variation];
          }
          final lowerVar = variation.toLowerCase();
          if (map.containsKey(lowerVar)) {
            return map[lowerVar];
          }
        }
      }
      return null;
    }

    for (final alias in aliases) {
      final value = lookupValue(alias);
      final normalized = _normalizeScoreValue(value);
      if (normalized != null) {
        return normalized;
      }
    }
    return null;
  }

  double? _normalizeScoreValue(dynamic raw) {
    if (raw == null) return null;
    double? value;
    if (raw is num) {
      value = raw.toDouble();
    } else if (raw is String) {
      final cleaned = raw.contains('/')
          ? raw.split('/').first
          : raw.replaceAll(RegExp(r'[^0-9\.\-]'), '');
      value = double.tryParse(cleaned.trim());
    }
    if (value == null || value.isNaN) return null;
    if (value > 100) return (value / 10).clamp(0, 10);
    if (value > 10) return (value / 10).clamp(0, 10);
    if (value <= 1) return (value * 10).clamp(0, 10);
    return value.clamp(0, 10);
  }

  List<String> get _sessionGeneratedTips {
    if (_realAnswers.isEmpty) return [];
    final tips = LinkedHashSet<String>();
    for (final evaluation in _realAnswers) {
      tips.addAll(_safeStringList(evaluation['suggestions']));
      tips.addAll(_safeStringList(evaluation['improvements']));
    }
    return tips.where((tip) => tip.trim().isNotEmpty).take(6).toList();
  }
  
  List<String> get _strengthHighlights {
    final items = <String>[];
    for (final evaluation in _realAnswers) {
      items.addAll(_safeStringList(evaluation['strengths']));
    }
    if (items.isEmpty) {
      return ['You stayed composed throughout the session.'];
    }
    return items.take(3).toList();
  }
  
  List<String> get _growthAreas {
    final items = <String>[];
    for (final evaluation in _realAnswers) {
      items.addAll(_safeStringList(evaluation['improvements']));
    }
    if (items.isEmpty) {
      return ['Add more specific results to strengthen your answers.'];
    }
    return items.take(3).toList();
  }
  
  List<String> get _nextFocus {
    if (_combinedTips.isNotEmpty) {
      return _combinedTips.take(3).toList();
    }
    return _fallbackTips.take(3).toList();
  }
  
  bool get _hasVideoInsights {
    if (widget.config.interviewMode != InterviewMode.video) return false;
    return _realAnswers.any((answer) {
      final analysis = answer['videoAnalysis'];
      return analysis is Map && analysis.isNotEmpty;
    });
  }
  
  Map<String, double> get _videoMetricAverages {
    final buckets = <String, List<double>>{};
    for (final answer in _realAnswers) {
      final analysis = answer['videoAnalysis'];
      if (analysis is Map<String, dynamic>) {
        analysis.forEach((key, value) {
          if (value is num) {
            buckets.putIfAbsent(key, () => []).add(value.toDouble());
          }
        });
      }
    }
    return buckets.map((key, values) {
      final avg = values.reduce((a, b) => a + b) / values.length;
      return MapEntry(key, double.parse(avg.toStringAsFixed(1)));
    });
  }

  void _refreshCombinedTips() {
    if (!mounted) return;
    final sessionTips = _sessionGeneratedTips;
    final combined = LinkedHashSet<String>()
      ..addAll(sessionTips)
      ..addAll(_tips);
    if (combined.isEmpty) {
      combined.addAll(_fallbackTips);
    }
    final list = combined.where((tip) => tip.trim().isNotEmpty).take(6).toList();
    setState(() {
      _combinedTips = list;
    });
    final hasSessionData = sessionTips.isNotEmpty;
    final hasRemoteData = _tips.any((tip) => !_fallbackTips.contains(tip));
    if ((hasSessionData || hasRemoteData) && list.isNotEmpty) {
      _cacheTipsForEnglishCoach(list);
    }
  }

  Future<void> _cacheTipsForEnglishCoach(List<String> tips) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(AppConstants.recentInterviewTipsKey, tips);
    } catch (e) {
      debugPrint('Failed to cache interview tips: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
    _loadProgressTips();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshCombinedTips();
      }
    });
  }

  Future<void> _loadProgressTips() async {
    try {
      final progress = await AIQuestionService.getProgress();
      if (mounted) {
        setState(() {
          _progressData = progress;
          _tips = (progress['improvement_tips'] as List?)?.cast<String>() ?? [];
          if (_tips.isEmpty) {
            _tips = List<String>.from(_fallbackTips);
          }
          _loadingTips = false;
        });
        _refreshCombinedTips();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingTips = false;
          _tips = List<String>.from(_fallbackTips);
        });
        _refreshCombinedTips();
      }
    }
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _scoreAnimationController = AnimationController(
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

    _scoreAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scoreAnimationController,
      curve: Curves.easeOut,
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
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _scoreAnimationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scoreAnimationController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  void _tryAgain() {
    _buttonController.forward().then((_) {
      _buttonController.reverse();
    });
    
    Navigator.pushReplacement(
      context,
      RouteTransitions.fadeScaleRoute(const ModeSelectionScreen()),
    );
  }

  void _goHome() {
    _buttonController.forward().then((_) {
      _buttonController.reverse();
    });
    
    Navigator.pushAndRemoveUntil(
      context,
      RouteTransitions.fadeScaleRoute(const HomeDashboard()),
      (route) => false,
    );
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
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _buildContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backButtonColor = isDark 
        ? Colors.white.withValues(alpha: 0.25) 
        : AppTheme.lightTextPrimary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingL,
        vertical: AppConstants.paddingM,
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: backButtonColor,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: Icon(
                Icons.arrow_back,
                color: iconColor,
                size: 22,
              ),
            ),
          ),
          
          const SizedBox(width: AppConstants.paddingM),
          
          // Title
          Text(
            'Interview Feedback',
            style: TextStyle(
              fontSize: ResponsiveUtils.getResponsiveFontSize(
                context,
                mobile: 18.0,
                tablet: 22.0,
                desktop: 26.0,
              ),
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.paddingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  SizedBox(height: AppConstants.paddingXXXL),
                  _buildScoreCard(),
                  SizedBox(height: AppConstants.paddingXXXL),
                  _buildSessionSummary(),
                  SizedBox(height: AppConstants.paddingXXXL),
                  _buildDetailedAnalytics(),
                  SizedBox(height: AppConstants.paddingXXXL),
                  if (widget.answersAndEvaluations != null && widget.answersAndEvaluations!.isNotEmpty)
                    _buildQuestionFeedback(),
                  if (widget.answersAndEvaluations != null && widget.answersAndEvaluations!.isNotEmpty)
                    SizedBox(height: AppConstants.paddingXXXL),
                  _buildImprovementTips(),
                  SizedBox(height: AppConstants.paddingXXXL),
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.analytics_outlined,
                color: primaryColor,
                size: 30,
              ),
              const SizedBox(width: AppConstants.paddingS),
              Text(
                'Interview Complete!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppConstants.paddingM),
          
          Text(
            'Great job completing your ${widget.config.jobRole} interview in ${widget.config.interviewMode.displayName} mode. Here\'s your detailed performance analysis.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        children: [
          Text(
            'Overall Performance',
            style: TextStyle(
              fontSize: ResponsiveUtils.getResponsiveFontSize(
                context,
                mobile: 20.0,
                tablet: 24.0,
                desktop: 28.0,
              ),
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          
          const SizedBox(height: AppConstants.paddingL),
          
          // Animated score display
          AnimatedBuilder(
            animation: _scoreAnimationController,
            builder: (context, child) {
              final targetScore = _scores['Overall']!;
              final animatedScore = (targetScore * _scoreAnimation.value).round();
              final normalized = (animatedScore / 10).clamp(0, 10).toDouble();
              return Column(
                children: [
                  Text(
                    '$animatedScore',
                    style: TextStyle(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        mobile: 64.0,
                        tablet: 72.0,
                        desktop: 80.0,
                      ),
                      fontWeight: FontWeight.w900,
                      color: _getScoreColor(normalized),
                    ),
                  ),
                  Text(
                    '/100',
                    style: TextStyle(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        mobile: 20.0,
                        tablet: 24.0,
                        desktop: 28.0,
                      ),
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ],
              );
            },
          ),
          
          const SizedBox(height: AppConstants.paddingL),
          
          // Score description
          Builder(
            builder: (context) {
              final normalizedOverall = (_scores['Overall']! / 10).clamp(0, 10).toDouble();
              final overallColor = _getScoreColor(normalizedOverall);
              return Container(
                padding: const EdgeInsets.all(AppConstants.paddingM),
                decoration: BoxDecoration(
                  color: overallColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  border: Border.all(
                    color: overallColor.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  _getScoreDescription(normalizedOverall),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: overallColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVideoMetric(String label, double score) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final normalized = _normalizeScoreValue(score) ?? 0.0;
    final scoreColor = _getScoreColor(normalized);
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingM,
        vertical: AppConstants.paddingS,
      ),
      decoration: BoxDecoration(
        color: scoreColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: scoreColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${(normalized * 10).round()}/100',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: scoreColor,
            ),
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 8) return AppTheme.successColor;
    if (score >= 6) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  String _getScoreDescription(double score) {
    if (score >= 9) return 'Outstanding Performance!';
    if (score >= 8) return 'Excellent Work!';
    if (score >= 7) return 'Good Performance';
    if (score >= 6) return 'Satisfactory';
    if (score >= 5) return 'Needs Improvement';
    return 'Significant Improvement Needed';
  }

  Widget _buildDetailedAnalytics() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detailed Analytics',
          style: TextStyle(
            fontSize: ResponsiveUtils.getResponsiveFontSize(
              context,
              mobile: 20.0,
              tablet: 24.0,
              desktop: 28.0,
            ),
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        
        const SizedBox(height: AppConstants.paddingL),
        
        // Analytics cards
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: ResponsiveUtils.isMobile(context) ? 2 : 4,
          crossAxisSpacing: AppConstants.paddingM,
          mainAxisSpacing: AppConstants.paddingM,
          childAspectRatio: 1.2,
          children: _scores.entries.where((entry) => entry.key != 'Overall').map((entry) {
            return GlassContainer(
              padding: const EdgeInsets.all(AppConstants.paddingM),
              isStrong: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingS),
                  Text(
                    '${entry.value.round()}/10',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _getScoreColor(entry.value),
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingS),
                  // Progress bar
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppTheme.textTertiary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: entry.value / 10,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _getScoreColor(entry.value),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSessionSummary() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session Summary',
            style: TextStyle(
              fontSize: ResponsiveUtils.getResponsiveFontSize(
                context,
                mobile: 20.0,
                tablet: 24.0,
                desktop: 28.0,
              ),
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          _buildSummarySection(
            title: 'What you did well',
            color: AppTheme.successColor,
            items: _strengthHighlights,
            icon: Icons.check_circle,
          ),
          const SizedBox(height: AppConstants.paddingL),
          _buildSummarySection(
            title: 'Needs attention',
            color: AppTheme.warningColor,
            items: _growthAreas,
            icon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: AppConstants.paddingL),
          _buildSummarySection(
            title: 'Next focus',
            color: AppTheme.infoColor,
            items: _nextFocus,
            icon: Icons.arrow_forward,
          ),
        ],
      ),
    );
  }
  
  Widget _buildSummarySection({
    required String title,
    required Color color,
    required List<String> items,
    required IconData icon,
  }) {
    final trimmed = items.where((item) => item.trim().isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: AppConstants.paddingS),
        ...trimmed.map((item) {
          return Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingXS),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: AppConstants.paddingS),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.9),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildQuestionFeedback() {
    if (widget.answersAndEvaluations == null || widget.answersAndEvaluations!.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Question-by-Question Feedback',
          style: TextStyle(
            fontSize: ResponsiveUtils.getResponsiveFontSize(
              context,
              mobile: 20.0,
              tablet: 24.0,
              desktop: 28.0,
            ),
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        
        const SizedBox(height: AppConstants.paddingL),
        
        // Feedback cards
        Column(
          children: widget.answersAndEvaluations!.asMap().entries.map((entry) {
            final index = entry.key;
            final evaluation = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              child: GlassContainer(
                padding: const EdgeInsets.all(AppConstants.paddingL),
                isStrong: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question header
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppConstants.paddingM),
                        Expanded(
                          child: Text(
                            evaluation['question'],
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingS,
                            vertical: AppConstants.paddingXS,
                          ),
                          decoration: BoxDecoration(
                            color: _getScoreColor((evaluation['score'] as num).toDouble()).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(AppConstants.radiusS),
                            border: Border.all(
                              color: _getScoreColor((evaluation['score'] as num).toDouble()).withOpacity(0.5),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '${((evaluation['score'] as num) * 10).round()}/100',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _getScoreColor((evaluation['score'] as num).toDouble()),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: AppConstants.paddingM),
                    
                    // User's answer
                    Container(
                      padding: const EdgeInsets.all(AppConstants.paddingM),
                      decoration: BoxDecoration(
                        color: surfaceColor.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Text(
                        evaluation['answer'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: AppConstants.paddingM),
                    
                    // Strengths
                    Builder(
                      builder: (context) {
                        final strengths = _safeStringList(evaluation['strengths']);
                        if (strengths.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Strengths',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.successColor,
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingS),
                            ...List<Widget>.generate(
                              strengths.length,
                              (i) => Container(
                                margin: const EdgeInsets.only(bottom: AppConstants.paddingXS),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: AppTheme.successColor,
                                      size: 16,
                                    ),
                                    const SizedBox(width: AppConstants.paddingS),
                                    Expanded(
                                      child: Text(
                                        strengths[i],
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingM),
                          ],
                        );
                      },
                    ),
                    
                    // Areas for improvement
                    Builder(
                      builder: (context) {
                        final improvements = _safeStringList(evaluation['improvements']);
                        if (improvements.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Areas for Improvement',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.warningColor,
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingS),
                            ...List<Widget>.generate(
                              improvements.length,
                              (i) => Container(
                                margin: const EdgeInsets.only(bottom: AppConstants.paddingXS),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.tips_and_updates,
                                      color: AppTheme.warningColor,
                                      size: 16,
                                    ),
                                    const SizedBox(width: AppConstants.paddingS),
                                    Expanded(
                                      child: Text(
                                        improvements[i],
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingM),
                          ],
                        );
                      },
                    ),
                    
                    // Suggestions
                    Builder(
                      builder: (context) {
                        final suggestions = _safeStringList(evaluation['suggestions']);
                        if (suggestions.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Suggestions',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingS),
                            ...List<Widget>.generate(
                              suggestions.length,
                              (i) => Container(
                                margin: const EdgeInsets.only(bottom: AppConstants.paddingXS),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.lightbulb,
                                      color: AppTheme.primaryColor,
                                      size: 16,
                                    ),
                                    const SizedBox(width: AppConstants.paddingS),
                                    Expanded(
                                      child: Text(
                                        suggestions[i],
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    
                    // Video Analysis (if available)
                    Builder(
                      builder: (context) {
                        final videoAnalysis = evaluation['videoAnalysis'] as Map<String, dynamic>?;
                        if (videoAnalysis == null || videoAnalysis.isEmpty) return const SizedBox.shrink();
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppConstants.paddingM),
                            Container(
                              padding: const EdgeInsets.all(AppConstants.paddingM),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                border: Border.all(
                                  color: AppTheme.primaryColor.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.videocam,
                                        color: AppTheme.primaryColor,
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppConstants.paddingS),
                                      Text(
                                        'Video Analysis',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppConstants.paddingM),
                                  // Video metrics - using new structure
                                  Wrap(
                                    spacing: AppConstants.paddingM,
                                    runSpacing: AppConstants.paddingS,
                                    children: [
                                      _buildVideoMetric('Eye Contact', (videoAnalysis['eye_contact_score'] ?? 0.0) * 10),
                                      _buildVideoMetric('Head Pose', (videoAnalysis['head_pose_score'] ?? 0.0) * 10),
                                      _buildVideoMetric('Posture', (videoAnalysis['posture_score'] ?? 0.0) * 10),
                                      _buildVideoMetric('Smile', (videoAnalysis['smile_score'] ?? 0.0) * 10),
                                      _buildVideoMetric('Mouth Movement', (videoAnalysis['mouth_movement_score'] ?? 0.0) * 10),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    
                    // Audio Analysis (if available)
                    Builder(
                      builder: (context) {
                        final audioAnalysis = evaluation['audioAnalysis'] as Map<String, dynamic>?;
                        if (audioAnalysis == null || audioAnalysis.isEmpty) return const SizedBox.shrink();
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppConstants.paddingM),
                            Container(
                              padding: const EdgeInsets.all(AppConstants.paddingM),
                              decoration: BoxDecoration(
                                color: AppTheme.infoColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                border: Border.all(
                                  color: AppTheme.infoColor.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.mic,
                                        color: AppTheme.infoColor,
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppConstants.paddingS),
                                      Text(
                                        'Audio Analysis',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.infoColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppConstants.paddingM),
                                  // Audio metrics
                                  Wrap(
                                    spacing: AppConstants.paddingM,
                                    runSpacing: AppConstants.paddingS,
                                    children: [
                                      _buildVideoMetric('Volume', (audioAnalysis['rms_volume'] ?? 0.0) * 100),
                                      _buildVideoMetric('Clarity', (1.0 - (audioAnalysis['silence_percentage'] ?? 0.0)) * 100),
                                      _buildVideoMetric('Speech Rate', (audioAnalysis['speech_rate'] ?? 0.0) / 2.0), // Normalize WPM to 0-100
                                      if (audioAnalysis['filler_words'] != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppConstants.paddingM,
                                            vertical: AppConstants.paddingS,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.warningColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                            border: Border.all(
                                              color: AppTheme.warningColor.withOpacity(0.3),
                                              width: 1,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Filler Words',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${audioAnalysis['filler_words']}',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.warningColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildImprovementTips() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final progressColor = isDark ? Colors.white : AppTheme.lightPrimaryColor;
    final sessionTips = _sessionGeneratedTips;
    final hasRemoteTips = _tips.any((tip) => !_fallbackTips.contains(tip));
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personalized Improvement Tips',
          style: TextStyle(
            fontSize: ResponsiveUtils.getResponsiveFontSize(
              context,
              mobile: 20.0,
              tablet: 24.0,
              desktop: 28.0,
            ),
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        
        const SizedBox(height: AppConstants.paddingL),
        
        if (_loadingTips && sessionTips.isEmpty && !hasRemoteTips)
          Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          )
        else
          Column(
            children: _composeTips().map((tip) {
              return Container(
                margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
                child: GlassContainer(
                  padding: const EdgeInsets.all(AppConstants.paddingM),
                  isStrong: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.tips_and_updates,
                        color: primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: AppConstants.paddingM),
                      Expanded(
                        child: Text(
                          tip,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  List<String> _composeTips() {
    final tips = LinkedHashSet<String>();
    tips.addAll(_sessionGeneratedTips);
    if (_tips.isNotEmpty) {
      tips.addAll(_tips);
    }
    if (tips.isEmpty) {
      tips.addAll(_fallbackTips);
    }
    return tips.where((tip) => tip.trim().isNotEmpty).take(6).toList();
  }

  Widget _buildActionButtons() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final borderColor = isDark ? Colors.white : primaryColor;
    final textColor = isDark ? Colors.white : primaryColor;
    
    return Row(
      children: [
        Expanded(
          child: ScaleTransition(
            scale: _buttonScaleAnimation,
            child: OutlinedButton(
              onPressed: _tryAgain,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: borderColor, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusL),
                ),
              ),
              child: Text(
                'Try Again',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
        
        const SizedBox(width: AppConstants.paddingM),
        
        Expanded(
          child: ScaleTransition(
            scale: _buttonScaleAnimation,
            child: ElevatedButton(
              onPressed: _goHome,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white, // Button text always white
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusL),
                ),
                elevation: 8,
              ),
              child: const Text(
                'Go Home',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}