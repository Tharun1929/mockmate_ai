import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../widgets/glass_container.dart';
import '../models/interview_models.dart';
import 'interview_screen.dart';

class ModeSelectionScreen extends StatefulWidget {
  const ModeSelectionScreen({super.key});

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen>
    with TickerProviderStateMixin {
  InterviewMode _selectedMode = InterviewMode.text;
  DifficultyLevel _selectedLevel = DifficultyLevel.beginner;
  JobRole? _selectedJobRole;
  InterviewType? _selectedInterviewType;

  late AnimationController _animationController;
  late AnimationController _buttonController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _buttonScaleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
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
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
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
  }

  @override
  void dispose() {
    _animationController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  void _selectMode(InterviewMode mode) {
    setState(() {
      _selectedMode = mode;
    });
  }

  void _selectLevel(DifficultyLevel level) {
    setState(() {
      _selectedLevel = level;
    });
  }

  void _selectJobRole(JobRole? role) {
    setState(() {
      _selectedJobRole = role;
    });
  }

  void _selectInterviewType(InterviewType type) {
    setState(() {
      _selectedInterviewType = type;
    });
  }

  void _startInterview() {
    _buttonController.forward().then((_) {
      _buttonController.reverse();
    });
    
    if (_selectedJobRole == null || 
        _selectedInterviewType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select Job Role and Interview Type'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
        
    final config = InterviewConfig(
      jobRole: _selectedJobRole!.displayName,
      interviewType: _selectedInterviewType!,
      difficultyLevel: _selectedLevel,
      interviewMode: _selectedMode,
    );
    
    Navigator.push(
      context,
      RouteTransitions.fadeScaleRoute(InterviewScreen(config: config)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App Bar
              _buildAppBar(textPrimary, surfaceColor, borderColor),
              
              // Main Content
              Expanded(
                child: _buildMainContent(
                  textPrimary, 
                  textSecondary, 
                  surfaceColor, 
                  borderColor, 
                  primaryColor,
                  isDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(Color textPrimary, Color surfaceColor, Color borderColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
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
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark 
                    ? surfaceColor.withValues(alpha: 0.3) 
                    : Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: borderColor.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(
                Icons.arrow_back,
                color: textPrimary,
                size: 20,
              ),
            ),
          ),
          
          const SizedBox(width: AppConstants.paddingM),
          
          // Title
          Text(
            'Mock Interview Setup',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color borderColor,
    Color primaryColor,
    bool isDark,
  ) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingL,
                vertical: AppConstants.paddingM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Job Role Dropdown
                  _buildJobRoleDropdown(
                    textPrimary, 
                    textSecondary, 
                    surfaceColor, 
                    borderColor,
                    isDark,
                  ),
                  const SizedBox(height: AppConstants.paddingXL),
                  
                  // Interview Type
                  _buildInterviewTypeSelection(
                    textPrimary, 
                    textSecondary, 
                    surfaceColor, 
                    borderColor, 
                    primaryColor,
                    isDark,
                  ),
                  const SizedBox(height: AppConstants.paddingXL),
                  
                  // Difficulty Level
                  _buildDifficultySelection(
                    textPrimary, 
                    textSecondary, 
                    surfaceColor, 
                    borderColor, 
                    primaryColor,
                    isDark,
                  ),
                  const SizedBox(height: AppConstants.paddingXL),
                  
                  // Interview Mode
                  _buildModeSelection(
                    textPrimary, 
                    textSecondary, 
                    surfaceColor, 
                    borderColor, 
                    primaryColor,
                    isDark,
                  ),
                  const SizedBox(height: AppConstants.paddingXL),
                  
                  // Start Button
                  _buildStartButton(primaryColor, textPrimary),
                  const SizedBox(height: AppConstants.paddingL),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildJobRoleDropdown(
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color borderColor,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Interview Subject',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: AppConstants.paddingM),
        Container(
          decoration: BoxDecoration(
            color: isDark 
                ? surfaceColor.withValues(alpha: 0.5) 
                : Colors.white,
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.3),
            ),
          ),
          child: DropdownButtonFormField<JobRole>(
            value: _selectedJobRole,
            decoration: InputDecoration(
              hintText: 'Choose a job role for your interview...',
              hintStyle: TextStyle(
                color: textSecondary,
                fontSize: 16,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingL,
                vertical: AppConstants.paddingM,
              ),
              border: InputBorder.none,
              suffixIcon: Icon(
                Icons.arrow_drop_down,
                color: textPrimary,
              ),
            ),
            dropdownColor: isDark ? surfaceColor : Colors.white,
            style: TextStyle(
              color: textPrimary,
              fontSize: 16,
            ),
            items: JobRole.values.map((role) {
              return DropdownMenuItem<JobRole>(
                value: role,
                child: Text(role.displayName),
              );
            }).toList(),
            onChanged: _selectJobRole,
            icon: const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _buildInterviewTypeSelection(
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color borderColor,
    Color primaryColor,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Interview Type',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: AppConstants.paddingM),
        Row(
          children: InterviewType.values.map((type) {
            final isSelected = _selectedInterviewType == type;
            return Expanded(
              child: GestureDetector(
                onTap: () => _selectInterviewType(type),
                child: Container(
                  margin: const EdgeInsets.only(right: AppConstants.paddingS),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.paddingL,
                    horizontal: AppConstants.paddingM,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? primaryColor 
                        : (isDark 
                            ? surfaceColor.withValues(alpha: 0.3) 
                            : Colors.white),
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    border: Border.all(
                      color: isSelected 
                          ? primaryColor 
                          : borderColor.withValues(alpha: 0.3),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        type == InterviewType.hrBehavioral 
                            ? 'HR' 
                            : type == InterviewType.technicalSkillBased 
                                ? 'TECHNICAL' 
                                : 'MIXED',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        type == InterviewType.hrBehavioral 
                            ? 'Behavioral' 
                            : type == InterviewType.technicalSkillBased 
                                ? 'Skill-Based' 
                                : 'Comprehensive',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isSelected 
                              ? Colors.white.withValues(alpha: 0.9) 
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDifficultySelection(
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color borderColor,
    Color primaryColor,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Difficulty Level',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: AppConstants.paddingM),
        Row(
          children: DifficultyLevel.values.map((level) {
            final isSelected = _selectedLevel == level;
            return Expanded(
              child: GestureDetector(
                onTap: () => _selectLevel(level),
                child: Container(
                  margin: const EdgeInsets.only(right: AppConstants.paddingS),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.paddingL,
                    horizontal: AppConstants.paddingM,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? primaryColor 
                        : (isDark 
                            ? surfaceColor.withValues(alpha: 0.3) 
                            : Colors.white),
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    border: Border.all(
                      color: isSelected 
                          ? primaryColor 
                          : borderColor.withValues(alpha: 0.3),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        level == DifficultyLevel.beginner 
                            ? 'Beginner' 
                            : level == DifficultyLevel.intermediate 
                                ? 'Intermediate' 
                                : 'Advanced',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        level == DifficultyLevel.beginner 
                            ? '1-2 Years' 
                            : level == DifficultyLevel.intermediate 
                                ? '3-5 Years' 
                                : '5+ Years',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isSelected 
                              ? Colors.white.withValues(alpha: 0.9) 
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildModeSelection(
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color borderColor,
    Color primaryColor,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Interview Mode',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: AppConstants.paddingM),
        ...InterviewMode.values.map((mode) {
          final isSelected = _selectedMode == mode;
          return Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
            child: GestureDetector(
              onTap: () => _selectMode(mode),
              child: Container(
                padding: const EdgeInsets.all(AppConstants.paddingL),
                decoration: BoxDecoration(
                  color: isDark 
                      ? surfaceColor.withValues(alpha: 0.5) 
                      : Colors.white,
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  border: Border.all(
                    color: isSelected 
                        ? primaryColor 
                        : borderColor.withValues(alpha: 0.3),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Icon
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? primaryColor.withValues(alpha: 0.1) 
                            : (isDark 
                                ? surfaceColor.withValues(alpha: 0.3) 
                                : Colors.grey.withValues(alpha: 0.1)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        mode.icon,
                        color: isSelected ? primaryColor : textPrimary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingL),
                    // Title and Description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mode.displayName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mode.description,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Duration
                    Text(
                      mode.duration,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildStartButton(Color primaryColor, Color textPrimary) {
    final isEnabled = _selectedJobRole != null && _selectedInterviewType != null;
    
    return ScaleTransition(
      scale: _buttonScaleAnimation,
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: isEnabled ? _startInterview : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: isEnabled 
                ? primaryColor 
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.textTertiary
                    : Colors.grey.shade300),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
            ),
            elevation: isEnabled ? 8 : 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.play_arrow,
                size: 24,
              ),
              const SizedBox(width: AppConstants.paddingS),
              Text(
                'Start Interview',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
