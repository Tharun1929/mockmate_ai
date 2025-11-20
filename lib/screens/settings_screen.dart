import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import '../theme/app_theme.dart';
import '../constants/app_constants.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../widgets/glass_container.dart';
import '../screens/home_dashboard.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _buttonController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _buttonScaleAnimation;

  final AuthService _authService = AuthService();

  // Settings state
  bool _allowAudioRecording = true;
  bool _notificationsEnabled = true;
  bool _analyticsEnabled = true;
  bool _crashReportingEnabled = true;

  @override
  void initState() {
    super.initState();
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
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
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

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _buttonController.dispose();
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
          child: Column(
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
                          _buildProfileSection(),
                          SizedBox(height: AppConstants.paddingXXXL),
                          _buildPreferencesSection(),
                          SizedBox(height: AppConstants.paddingXXXL),
                          _buildPrivacySection(),
                          SizedBox(height: AppConstants.paddingXXXL),
                          _buildDataSection(),
                          SizedBox(height: AppConstants.paddingXXXL),
                          _buildAppInfoSection(),
                          SizedBox(height: AppConstants.paddingXXXL),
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

  Widget _buildAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backButtonColor = isDark 
        ? Colors.white.withValues(alpha: 0.25) 
        : AppTheme.lightTextPrimary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingXL,
        vertical: AppConstants.paddingL,
      ),
      decoration: BoxDecoration(
        color: isDark 
            ? surfaceColor.withOpacity(0.3) 
            : Colors.white.withOpacity(0.1),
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
                color: backButtonColor,
                borderRadius: BorderRadius.circular(22),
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
              'Settings & Privacy',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 44), // Balance the back button
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Settings & Privacy',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: primaryColor,
            ),
          ),
          SizedBox(height: AppConstants.paddingS),
          Text(
            'Manage your preferences and data',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection() {
    final user = _authService.currentUser;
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
                'Profile',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.person,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          // User info card
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingL),
            decoration: BoxDecoration(
              color: isDark 
                  ? surfaceColor 
                  : AppTheme.lightCardColor,
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                // User avatar
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [primaryColor, isDark ? AppTheme.primaryVariant : primaryColor],
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Center(
                    child: Text(
                      user?.displayName?.isNotEmpty == true 
                        ? user!.displayName![0].toUpperCase() 
                        : user?.email?.isNotEmpty == true
                          ? user!.email![0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                      ),
                    ),
                  ),
                ),
                
                SizedBox(width: AppConstants.paddingL),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'User',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      SizedBox(height: AppConstants.paddingXS),
                      Text(
                        user?.email ?? 'user@example.com',
                        style: TextStyle(
                          fontSize: 15,
                          color: textSecondary,
                        ),
                      ),
                      SizedBox(height: AppConstants.paddingXS),
                      if (user?.role.displayName != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingS,
                            vertical: AppConstants.paddingXS,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user!.role.displayName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          // Edit profile button
          ScaleTransition(
            scale: _buttonScaleAnimation,
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  _buttonController.forward().then((_) {
                    _buttonController.reverse();
                  });
                  _navigateToEditProfile();
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                  ),
                  side: BorderSide(color: primaryColor.withOpacity(0.5)),
                ),
                child: Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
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
                'Preferences',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.settings,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          _buildToggleSetting(
            title: 'Allow Audio Recording',
            subtitle: 'For voice interview practice',
            value: _allowAudioRecording,
            onChanged: (value) {
              setState(() {
                _allowAudioRecording = value;
              });
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildToggleSetting(
            title: 'Enable Notifications',
            subtitle: 'Get updates and reminders',
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() {
                _notificationsEnabled = value;
              });
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return _buildToggleSetting(
                title: 'Dark Mode',
                subtitle: 'Enable dark theme',
                value: themeProvider.themeMode == ThemeMode.dark,
                onChanged: (value) {
                  if (value) {
                    themeProvider.setDarkMode();
                  } else {
                    themeProvider.setLightMode();
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacySection() {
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
                'Privacy',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.lock,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          _buildToggleSetting(
            title: 'Analytics',
            subtitle: 'Help improve the app',
            value: _analyticsEnabled,
            onChanged: (value) {
              setState(() {
                _analyticsEnabled = value;
              });
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildToggleSetting(
            title: 'Crash Reporting',
            subtitle: 'Send crash reports to help fix bugs',
            value: _crashReportingEnabled,
            onChanged: (value) {
              setState(() {
                _crashReportingEnabled = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDataSection() {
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
                'Data Management',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.data_usage,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          _buildActionButton(
            title: 'Export Data',
            subtitle: 'Download your practice history',
            icon: Symbols.download,
            onTap: () {
              _buttonController.forward().then((_) {
                _buttonController.reverse();
              });
              // TODO: Implement export data functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Data export started!'),
                  backgroundColor: AppTheme.primaryColor,
                ),
              );
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildActionButton(
            title: 'Clear Cache',
            subtitle: 'Free up storage space',
            icon: Symbols.cleaning_services,
            onTap: () {
              _buttonController.forward().then((_) {
                _buttonController.reverse();
              });
              // TODO: Implement clear cache functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Cache cleared successfully!'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppInfoSection() {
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
                'App Information',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.info,
                color: primaryColor,
                size: 24,
              ),
            ],
          ),
          
          SizedBox(height: AppConstants.paddingL),
          
          _buildInfoItem(
            title: 'Version',
            value: '1.0.0',
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildInfoItem(
            title: 'Build',
            value: '2024.01.001',
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildActionButton(
            title: 'Check for Updates',
            subtitle: 'Make sure you have the latest version',
            icon: Symbols.system_update,
            onTap: () {
              _buttonController.forward().then((_) {
                _buttonController.reverse();
              });
              // TODO: Implement check for updates functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('You are using the latest version!'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          _buildActionButton(
            title: 'Contact Support',
            subtitle: 'Get help with any issues',
            icon: Symbols.support,
            onTap: () {
              _buttonController.forward().then((_) {
                _buttonController.reverse();
              });
              // TODO: Implement contact support functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Support contact feature coming soon!'),
                  backgroundColor: AppTheme.primaryColor,
                ),
              );
            },
          ),
          
          SizedBox(height: AppConstants.paddingM),
          
          ScaleTransition(
            scale: _buttonScaleAnimation,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _buttonController.forward().then((_) {
                    _buttonController.reverse();
                  });
                  // TODO: Implement sign out functionality
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sign out feature coming soon!'),
                      backgroundColor: AppTheme.primaryColor,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  foregroundColor: Colors.white, // Error button text should always be white
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                  ),
                  elevation: 5,
                ),
                child: const Text(
                  'Sign Out',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleSetting({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final textTertiary = isDark ? AppTheme.textTertiary : AppTheme.lightTextTertiary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return ScaleTransition(
      scale: _buttonScaleAnimation,
      child: GlassContainer(
        padding: const EdgeInsets.all(AppConstants.paddingM),
        isStrong: true,
        onTap: onTap,
        isAnimated: true,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppConstants.radiusRound),
              ),
              child: Icon(
                icon,
                color: primaryColor,
                size: 22,
              ),
            ),
            SizedBox(width: AppConstants.paddingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Symbols.arrow_forward_ios,
              color: textTertiary,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required String title,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: isDark 
            ? surfaceColor 
            : AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(),
      ),
    );
    // Refresh the screen after returning from edit profile
    if (mounted) {
      setState(() {});
    }
  }
}

// Edit Profile Screen
class EditProfileScreen extends StatefulWidget {
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  UserRole? _selectedRole;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    final user = _authService.currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
      _emailController.text = user.email ?? '';
      _selectedRole = user.role;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Show loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        // Update user profile in Firebase
        await _authService.updateUserProfile(
          displayName: _nameController.text.trim(),
        );

        // Close loading dialog
        if (mounted) Navigator.pop(context);

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully!'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }

        // Return to settings screen
        if (mounted) Navigator.pop(context);
      } catch (e) {
        // Close loading dialog
        if (mounted) Navigator.pop(context);

        // Show error message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update profile: ${e.toString()}'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
    final backButtonColor = isDark 
        ? Colors.white.withValues(alpha: 0.25) 
        : AppTheme.lightTextPrimary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL,
                  vertical: AppConstants.paddingM,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: backButtonColor,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: borderColor.withOpacity(0.3)),
                        ),
                        child: Icon(
                          Symbols.arrow_back,
                          color: iconColor,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingM),
                    Expanded(
                      child: Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              
              // Form
              Expanded(
                child: SingleChildScrollView(
                  padding: ResponsiveUtils.getResponsivePadding(context),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassContainer(
                          padding: const EdgeInsets.all(AppConstants.paddingL),
                          isStrong: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Builder(
                                builder: (context) {
                                  final isDark = Theme.of(context).brightness == Brightness.dark;
                                  final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
                                  final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
                                  final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
                                  final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
                                  final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
                                  
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Personal Information',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: AppConstants.paddingL),
                                      
                                      // Name field
                                      TextFormField(
                                        controller: _nameController,
                                        style: TextStyle(color: textPrimary),
                                        decoration: InputDecoration(
                                          labelText: 'Full Name',
                                          labelStyle: TextStyle(color: textSecondary),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                            borderSide: BorderSide(color: borderColor),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                            borderSide: BorderSide(color: primaryColor),
                                          ),
                                          filled: true,
                                          fillColor: surfaceColor,
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Please enter your name';
                                          }
                                          return null;
                                        },
                                      ),
                                      
                                      const SizedBox(height: AppConstants.paddingL),
                                      
                                      // Email field (read-only)
                                      TextFormField(
                                        controller: _emailController,
                                        enabled: false,
                                        style: TextStyle(color: textSecondary),
                                        decoration: InputDecoration(
                                          labelText: 'Email',
                                          labelStyle: TextStyle(color: textSecondary),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                            borderSide: BorderSide(color: borderColor),
                                          ),
                                          filled: true,
                                          fillColor: isDark 
                                              ? surfaceColor.withOpacity(0.5) 
                                              : AppTheme.lightSurfaceColor,
                                        ),
                                      ),
                                      
                                      const SizedBox(height: AppConstants.paddingL),
                                      
                                      // Role selection
                                      Text(
                                        'Role',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: AppConstants.paddingS),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingM),
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          borderRadius: BorderRadius.circular(AppConstants.radiusM),
                                          border: Border.all(color: borderColor),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<UserRole>(
                                            value: _selectedRole,
                                            isExpanded: true,
                                            icon: Icon(Icons.arrow_drop_down, color: textPrimary),
                                            dropdownColor: isDark ? surfaceColor : Colors.white,
                                            style: TextStyle(
                                              color: textPrimary,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            items: UserRole.values.map((role) {
                                              return DropdownMenuItem<UserRole>(
                                                value: role,
                                                child: Row(
                                                  children: [
                                                    Icon(role.icon, color: primaryColor, size: 20),
                                                    const SizedBox(width: AppConstants.paddingS),
                                                    Text(
                                                      role.displayName,
                                                      style: TextStyle(color: textPrimary),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (value) {
                                              setState(() {
                                                _selectedRole = value;
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: AppConstants.paddingXXXL),
                        
                        // Save button
                        Builder(
                          builder: (context) {
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
                            
                            return SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _saveProfile,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white, // Button text always white
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                                  ),
                                  elevation: 8,
                                ),
                                child: const Text(
                                  'Save Changes',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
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
}