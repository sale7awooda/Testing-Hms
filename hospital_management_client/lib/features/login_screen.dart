// lib/features/auth/presentation/screens/login_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../../app/theme.dart';
import '../../../../core/providers/auth_provider.dart';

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
  final bool _serverOnline = false;
  String? _selectedRole;

  // Demo credentials data - UPDATED to match database
  final List<Map<String, String>> _demoUsers = [
    {
      'username': 'admin',
      'password': 'admin123',
      'role': 'admin',
      'roleDisplay': 'administrator'.tr()
    },
    {
      'username': 'reception',
      'password': 'Reception123',
      'role': 'receptionist',
      'roleDisplay': 'receptionist'.tr()
    },
    {
      'username': 'manager',
      'password': 'Manager123',
      'role': 'manager',
      'roleDisplay': 'manager'.tr()
    },
    {
      'username': 'labtech',
      'password': 'Labtech123',
      'role': 'labTech', // FIXED: was 'lapTech'
      'roleDisplay': 'lab_technician'.tr()
    },
    {
      'username': 'accountant',
      'password': 'Accountant123',
      'role': 'accountant',
      'roleDisplay': 'accountant'.tr()
    },
    {
      'username': 'drjohn',
      'password': 'Doctor123',
      'role': 'doctor',
      'roleDisplay': 'doctor'.tr()
    },
    {
      'username': 'nurseemily',
      'password': 'Nurse123',
      'role': 'nurse',
      'roleDisplay': 'nurse'.tr()
    },
  ];

  @override
  void initState() {
    super.initState();
    // _checkServerStatus();
    _loadStoredUser();
    // Set initial selected role to admin
    _selectedRole = _demoUsers.first['role'];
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
        ref,
      );

      if (success && mounted) {
        debugPrint('✅ Login successful, navigating to dashboard...');
        context.go('/dashboard');
      } else {
        setState(() {
          _errorMessage = 'login.invalid_credentials'.tr();
        });
        debugPrint('❌ Login failed - invalid credentials');
      }
    } on DioException catch (e) {
      debugPrint('📡 Dio error during login:');
      debugPrint('   Status: ${e.response?.statusCode}');
      debugPrint('   Message: ${e.response?.statusMessage}');
      debugPrint('   Data: ${e.response?.data}');
      
      String errorMessage = 'login.connection_failed'.tr();
      if (e.response?.data != null && e.response!.data['error'] != null) {
        errorMessage = e.response!.data['error'];
      }
      
      setState(() {
        _errorMessage = errorMessage;
      });
    } catch (e) {
      debugPrint('💥 General login error: $e');
      setState(() {
        _errorMessage = 'login.connection_failed'.tr();
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Future<void> _checkServerStatus() async {
  //   try {
  //     final dio = Dio();
  //     final response = await dio.get(
  //       'http://10.43.139.250:5001/api/health',
  //       options: Options(
  //         receiveTimeout: const Duration(seconds: 10),
  //         sendTimeout: const Duration(seconds: 10),
  //       ),
  //     );
  //     if (mounted) {
  //       setState(() => _serverOnline = response.statusCode == 200);
  //     }
  //     debugPrint('✅ Server status check: ${response.statusCode}');
  //   } catch (e) {
  //     if (mounted) {
  //       setState(() => _serverOnline = false);
  //     }
  //     debugPrint('❌ Server status check failed: $e');
  //   }
  // }

  void _onRoleSelected(String role) {
    setState(() {
      _selectedRole = role;
      // Find the user with the selected role and populate the text fields
      final user = _demoUsers.firstWhere((user) => user['role'] == role);
      _usernameController.text = user['username']!;
      _passwordController.text = user['password']!;
    });
    debugPrint('🎯 Role selected: $role, username: ${_usernameController.text}');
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

  // ... (all the responsive layout methods remain the same)
  double _getHorizontalPadding(double screenWidth) {
    if (screenWidth < 600) return 20;
    if (screenWidth < 1024) return 80;
    if (screenWidth < 1440) return 200;
    return 300;
  }

  double _getVerticalPadding(double screenHeight) {
    if (screenHeight < 700) return 20;
    if (screenHeight < 900) return 40;
    return 60;
  }

  double _getMaxWidth(double screenWidth) {
    if (screenWidth < 600) return 400;
    if (screenWidth < 1024) return 450;
    return 500;
  }

  double _getHeaderSpacing(double screenHeight) {
    if (screenHeight < 700) return 20;
    if (screenHeight < 900) return 26;
    return 30;
  }

  double _getFooterSpacing(double screenHeight) {
    if (screenHeight < 700) return 20;
    if (screenHeight < 900) return 28;
    return 32;
  }

  Widget _buildHeader(bool isMobile, bool isTablet) {
    final iconSize = isMobile
        ? 80.0
        : isTablet
            ? 100.0
            : 120.0;
    final iconInnerSize = isMobile
        ? 36.0
        : isTablet
            ? 44.0
            : 56.0;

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
          'app.name'.tr(),
          style: _getTitleStyle(isMobile, isTablet),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: isMobile ? 8 : 12),

        // Subtitle
        Text(
          'app.management_system'.tr(),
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
                  label: 'login.username'.tr(),
                  icon: Icons.person_outline,
                  isMobile: isMobile,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'please_enter_username'.tr();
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
                  label: 'login.password'.tr(),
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
                    return 'please_enter_password'.tr();
                  }
                  return null;
                },
              ),
              SizedBox(height: isMobile ? 16 : 20),

              // Role Selection Choice Chips
              _buildRoleSelectionChips(isMobile),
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
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          'login.sign_in'.tr(),
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                            fontSize: isMobile ? 16 : 18,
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

  Widget _buildRoleSelectionChips(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'login.select_role'.tr(),
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.grey600,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: isMobile ? 12 : 16),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: isMobile ? 4 : 10,
            runSpacing: isMobile ? 4 : 6,
            children: _demoUsers
                .map((user) => _buildRoleChip(
                      role: user['role']!,
                      label: user['roleDisplay']!,
                      isMobile: isMobile,
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleChip({
    required String role,
    required String label,
    required bool isMobile,
  }) {
    final isSelected = _selectedRole == role;

    return ChoiceChip(
      label: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color: isSelected ? AppColors.white : AppColors.grey800,
          fontSize: isMobile ? 13 : 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          _onRoleSelected(role);
        }
      },
      backgroundColor: AppColors.grey100,
      selectedColor: AppColors.primary,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.grey400,
        width: 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 6 : 10,
        vertical: isMobile ? 4 : 5,
      ),
      visualDensity: VisualDensity.compact,
      labelPadding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                _serverOnline
                    ? 'login.server_online'.tr()
                    : 'login.server_offline'.tr(),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}