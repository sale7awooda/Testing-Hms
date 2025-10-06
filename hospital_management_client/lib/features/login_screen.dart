import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(text: 'admin');
  final _passwordController = TextEditingController(text: 'admin123');
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _errorMessage = '';
  bool _serverOnline = false;

  @override
  void initState() {
    super.initState();
    _checkServerStatus();
    _loadStoredUser();
  }
  void _loadStoredUser() {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final auth = ref.read(authProvider);
    auth.loadStoredUser(ref);
  });
}
  Future<void> _login() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() {
    _isLoading = true;
    _errorMessage = '';
  });

  try {
    final auth = ref.read(authProvider);
    final success = await auth.login(
      _usernameController.text.trim(),
      _passwordController.text,
      ref, // Pass the ref to access providers
    );

    if (success && mounted) {
      context.go('/dashboard');
      debugPrint('Login successful - Navigated to dashboard');
    } else {
      setState(() {
        _errorMessage = 'Invalid credentials. Please try again.';
      });
    }
  } catch (e) {
    debugPrint('Login error: $e');
    setState(() {
      _errorMessage = 'Connection failed. Please check if server is running.';
    });
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}
  
  Future<void> _checkServerStatus() async {
    try {
      final dio = Dio();
      final response = await dio.get(
        'http://localhost:5001/api/health',
        options: Options(receiveTimeout: const Duration(seconds: 3)),
      );
      if (mounted) {
        setState(() => _serverOnline = response.statusCode == 200);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _serverOnline = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1024;
    
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: _getHorizontalPadding(screenSize.width),
              vertical: _getVerticalPadding(screenSize.height),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: _getMaxWidth(screenSize.width),
                minHeight: screenSize.height,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Header Section
                  _buildHeader(isMobile, isTablet),

                  // Spacing between header and form
                  SizedBox(height: _getHeaderSpacing(screenSize.height)),

                  // Login Card
                  _buildLoginCard(isMobile, isTablet, screenSize.width),

                  // Footer Section
                  SizedBox(height: _getFooterSpacing(screenSize.height)),
                  _buildFooter(isMobile, isTablet),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Responsive layout calculations
  double _getHorizontalPadding(double screenWidth) {
    if (screenWidth < 600) return 20; // Mobile
    if (screenWidth < 1024) return 80; // Tablet
    if (screenWidth < 1440) return 200; // Small desktop
    return 300; // Large desktop
  }

  double _getVerticalPadding(double screenHeight) {
    if (screenHeight < 700) return 20; // Small screens
    if (screenHeight < 900) return 40; // Medium screens
    return 60; // Large screens
  }

  double _getMaxWidth(double screenWidth) {
    if (screenWidth < 600) return 400; // Mobile
    if (screenWidth < 1024) return 450; // Tablet
    return 500; // Desktop
  }

  double _getHeaderSpacing(double screenHeight) {
    if (screenHeight < 700) return 24;
    if (screenHeight < 900) return 32;
    return 40;
  }

  double _getFooterSpacing(double screenHeight) {
    if (screenHeight < 700) return 20;
    if (screenHeight < 900) return 28;
    return 32;
  }

  Widget _buildHeader(bool isMobile, bool isTablet) {
    final iconSize = isMobile ? 80.0 : isTablet ? 100.0 : 120.0;
    final iconInnerSize = isMobile ? 36.0 : isTablet ? 44.0 : 56.0;

    return Column(
      children: [
        // App Icon/Logo
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.2),
            shape: isMobile ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isMobile ? null : AppBorderRadius.borderRadiusXL,
          ),
          child: Icon(
            Icons.medical_services,
            color: AppColors.white,
            size: iconInnerSize,
          ),
        ),
        SizedBox(height: isMobile ? 16 : 24),

        // Title
        Text(
          'All Care Hospital',
          style: _getTitleStyle(isMobile, isTablet),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: isMobile ? 8 : 12),

        // Subtitle
        Text(
          'Management System',
          style: _getSubtitleStyle(isMobile, isTablet),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  TextStyle _getTitleStyle(bool isMobile, bool isTablet) {
    if (isMobile) {
      return AppTextStyles.heading1.copyWith(
        color: AppColors.white,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      );
    } else if (isTablet) {
      return AppTextStyles.headingLarge.copyWith(
        color: AppColors.white,
        fontSize: 32,
        fontWeight: FontWeight.w700,
      );
    } else {
      return AppTextStyles.headingXLarge.copyWith(
        color: AppColors.white,
        fontSize: 36,
        fontWeight: FontWeight.w700,
      );
    }
  }

  TextStyle _getSubtitleStyle(bool isMobile, bool isTablet) {
    return AppTextStyles.heading4.copyWith(
      color: AppColors.white.withValues(alpha: 0.9),
      fontSize: isMobile ? 16 : 18,
    );
  }

  Widget _buildLoginCard(bool isMobile, bool isTablet, double screenWidth) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      margin: EdgeInsets.symmetric(
        horizontal: isMobile ? 0 : (screenWidth * 0.05),
      ),
      child: Container(
        padding: EdgeInsets.all(isMobile ? 20 : 32),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Error Message
              if (_errorMessage.isNotEmpty) ...[
                _buildErrorMessage(),
                SizedBox(height: isMobile ? 16 : 20),
              ],

              // Username Field
              TextFormField(
                controller: _usernameController,
                decoration: _buildInputDecoration(
                  label: 'Username',
                  icon: Icons.person_outline,
                  isMobile: isMobile,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your username';
                  }
                  return null;
                },
              ),
              SizedBox(height: isMobile ? 16 : 20),

              // Password Field
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: _buildInputDecoration(
                  label: 'Password',
                  icon: Icons.lock_outline,
                  isMobile: isMobile,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.grey400,
                      size: isMobile ? 20 : 24,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your password';
                  }
                  return null;
                },
              ),
              SizedBox(height: isMobile ? 24 : 32),

              // Login Button
              SizedBox(
                width: double.infinity,
                height: isMobile ? 48 : 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppBorderRadius.borderRadiusMD,
                    ),
                    shadowColor: AppColors.primary.withValues(alpha: 0.3),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: isMobile ? 18 : 20,
                          height: isMobile ? 18 : 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: const AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          'SIGN IN',
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                            fontSize: isMobile ? 16 : 18,
                          ),
                        ),
                ),
              ),

              // Demo credentials for smaller screens
              if (isMobile) ...[
                SizedBox(height: 20),
                _buildDemoCredentials(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
    required bool isMobile,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: isMobile ? 20 : 24),
      border: OutlineInputBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
        borderSide: const BorderSide(color: AppColors.grey200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
        borderSide: const BorderSide(color: AppColors.grey200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      filled: true,
      fillColor: AppColors.grey50,
      contentPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 20,
        vertical: isMobile ? 14 : 18,
      ),
      labelStyle: TextStyle(
        fontSize: isMobile ? 14 : 16,
        color: AppColors.grey600,
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isMobile, bool isTablet) {
    return Column(
      children: [
        // Server Status
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.1),
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _serverOnline ? Icons.check_circle : Icons.error_outline,
                color: _serverOnline ? AppColors.success : AppColors.warning,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _serverOnline ? 'Server Online' : 'Server Offline',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        // Demo credentials for larger screens
        if (!isMobile) ...[
          const SizedBox(height: 16),
          _buildDemoCredentials(),
        ],

        // User roles info
        const SizedBox(height: 16),
        _buildUserRolesInfo(isMobile, isTablet),
      ],
    );
  }

  Widget _buildDemoCredentials() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.1),
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: Column(
        children: [
          Text(
            'Demo Credentials',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _buildUserCredentialsList(),
        ],
      ),
    );
  }

  Widget _buildUserCredentialsList() {
    final users = [
      {'username': 'admin', 'password': 'admin123', 'role': 'Administrator'},
      {'username': 'reception', 'password': 'Reception123', 'role': 'Receptionist'},
      {'username': 'manager', 'password': 'Manager123', 'role': 'Manager'},
      {'username': 'labtech', 'password': 'Labtech123', 'role': 'Lab Technician'},
      {'username': 'accountant', 'password': 'Accountant123', 'role': 'Accountant'},
    ];

    return Column(
      children: users.map((user) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                '${user['username']}: ${user['password']}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.white.withValues(alpha: 0.8),
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Text(
                '(${user['role']})',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.white.withValues(alpha: 0.6),
                  fontSize: 10,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildUserRolesInfo(bool isMobile, bool isTablet) {
    final roles = {
      'Administrator': 'Full system access and management',
      'Receptionist': 'Patient registration and appointments',
      'Manager': 'Department management and oversight',
      'Lab Technician': 'Laboratory tests and results',
      'Accountant': 'Billing and financial management',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.05),
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Text(
            'User Roles & Permissions',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...roles.entries.map((entry) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 6, right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${entry.key}: ',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        TextSpan(
                          text: entry.value,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}