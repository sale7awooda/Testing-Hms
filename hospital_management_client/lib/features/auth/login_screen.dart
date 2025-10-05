import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/providers/auth_provider.dart';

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
      );

      if (success && mounted) {
        // FIXED: Use GoRouter navigation
        context.goNamed('dashboard');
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
    final isMobile = AppLayout.isMobile(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.horizontalLG,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppLayout.getContainerMaxWidth(context),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Header Section
                  _buildHeader(isMobile),
                  
                  // Login Card
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppBorderRadius.borderRadiusXL,
                    ),
                    child: Padding(
                      padding: AppSpacing.paddingXL,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // Error Message
                            if (_errorMessage.isNotEmpty)
                              Container(
                                width: double.infinity,
                                padding: AppSpacing.paddingMD,
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha:0.1),
                                  borderRadius: AppBorderRadius.borderRadiusMD,
                                  border: Border.all(
                                    color: AppColors.error.withValues(alpha:0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: AppColors.error,
                                      size: 20,
                                    ),
                                    SizedBox(width: AppSpacing.sm),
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
                              ),
                            if (_errorMessage.isNotEmpty)
                              SizedBox(height: AppSpacing.lg),

                            // Username Field
                            TextFormField(
                              controller: _usernameController,
                              decoration: InputDecoration(
                                labelText: 'Username',
                                prefixIcon: const Icon(Icons.person_outline),
                                border: OutlineInputBorder(
                                  borderRadius: AppBorderRadius.borderRadiusMD,
                                ),
                                filled: true,
                                fillColor: AppColors.grey50,
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your username';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: AppSpacing.lg),

                            // Password Field
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: AppColors.grey500,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: AppBorderRadius.borderRadiusMD,
                                ),
                                filled: true,
                                fillColor: AppColors.grey50,
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your password';
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: AppSpacing.xl),

                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.white,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppBorderRadius.borderRadiusMD,
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation(Colors.white),
                                        ),
                                      )
                                    : Text(
                                        'SIGN IN',
                                        style: AppTextStyles.body.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  // Server Status & Default Credentials
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Column(
      children: [
        // App Icon/Logo
        Container(
          width: isMobile ? 100 : 120,
          height: isMobile ? 100 : 120,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha:0.2),
            borderRadius: AppBorderRadius.borderRadiusXL,
          ),
          child: Icon(
            Icons.medical_services,
            color: AppColors.white,
            size: isMobile ? 44 : 56,
          ),
        ),
        SizedBox(height: AppSpacing.md),
        
        // Title
        Text(
          'Hospital Management \nSystem',
          style: AppLayout.responsiveHeading1(context).copyWith(
            color: AppColors.white,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.sm),
        
        // Subtitle
        Text(
          'Complete Medical System',
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.white.withValues(alpha:0.8),
          ),
        ),SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        // Server Status
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha:0.1),
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _serverOnline ? Icons.check_circle : Icons.error_outline,
                color: _serverOnline ? AppColors.success : AppColors.warning,
                size: 16,
              ),
              SizedBox(width: AppSpacing.sm),
              Text(
                _serverOnline ? 'Server Online' : 'Server Offline',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.white.withValues(alpha:0.9),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.lg),

        // Default Credentials
        Container(
          padding: AppSpacing.paddingMD,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha:0.1),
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
              SizedBox(height: AppSpacing.sm),
              Text(
                'Username: admin\nPassword: admin123',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.white.withValues(alpha:0.8),
                ),
                textAlign: TextAlign.center,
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