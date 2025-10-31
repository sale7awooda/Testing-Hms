// core/providers/auth_provider.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider {
  final ApiService _apiService = ApiService();
  
  // core/providers/auth_provider.dart - UPDATED login method
Future<bool> login(String username, String password, WidgetRef ref) async {
  try {
    debugPrint('🔐 Attempting login for user: $username');
    debugPrint('🌐 Server URL: ${ApiService.baseUrl}');
    
    final response = await _apiService.post('/auth/login', {
      'username': username.trim(),
      'password': password,
    });
    
    debugPrint('📥 Login response received: ${response.statusCode}');
    debugPrint('📦 Response data: ${response.data}');
    
    if (response.statusCode == 200) {
      final responseData = response.data;
      
      // Handle different response formats
      String? token;
      Map<String, dynamic>? userData;
      
      if (responseData is Map<String, dynamic>) {
        token = responseData['token'];
        userData = responseData['user'];
        
        // If user data is nested differently, try to extract it
        userData ??= responseData;
      }
      
      if (token != null && userData != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        await prefs.setString('user', json.encode(userData));
        
        // Set user in provider
        try {
          final user = User.fromJson(userData);
          ref.read(userProvider.notifier).setUser(user);
          
          debugPrint('✅ Login successful for user: ${user.username}');
          debugPrint('🎯 User role: ${user.role}');
          debugPrint('🔑 Token stored: ${token.substring(0, 20)}...');
          return true;
        } catch (e) {
          debugPrint('❌ Error parsing user data: $e');
          return false;
        }
      } else {
        debugPrint('❌ Login failed: Missing token or user data');
        debugPrint('   Token: $token');
        debugPrint('   User data: $userData');
        return false;
      }
    } else {
      debugPrint('❌ Login failed: HTTP ${response.statusCode}');
      debugPrint('   Response: ${response.data}');
      return false;
    }
  } on DioException catch (e) {
    debugPrint('📡 Dio error during login:');
    debugPrint('   Error type: ${e.type}');
    debugPrint('   Message: ${e.message}');
    debugPrint('   Status: ${e.response?.statusCode}');
    debugPrint('   Response data: ${e.response?.data}');
    
    // Handle specific error cases
    if (e.response?.statusCode == 401) {
      debugPrint('❌ Authentication failed - invalid credentials');
    } else if (e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout) {
      debugPrint('⏰ Server timeout');
    } else if (e.type == DioExceptionType.connectionError) {
      debugPrint('🔌 Connection error - server unreachable');
    }
    
    return false;
  } catch (e) {
    debugPrint('💥 Unexpected login error: $e');
    return false;
  }
}
  Future<void> logout(WidgetRef ref) async {
    try {
      await ApiService.clearAuthData();
      ref.read(userProvider.notifier).clearUser();
      debugPrint('👋 User logged out successfully');
    } catch (e) {
      debugPrint('💥 Error during logout: $e');
    }
  }

  Future<void> loadStoredUser(WidgetRef ref) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user');
      final token = prefs.getString('token');
      
      debugPrint('📖 Loading stored user data...');
      debugPrint('   User JSON exists: ${userJson != null}');
      debugPrint('   Token exists: ${token != null && token.isNotEmpty}');
      
      if (userJson != null && token != null && token.isNotEmpty) {
        final userMap = json.decode(userJson);
        final user = User.fromJson(userMap);
        ref.read(userProvider.notifier).setUser(user);
        debugPrint('✅ Stored user loaded successfully: ${user.username}');
        debugPrint('🎯 User role: ${user.role}');
      } else {
        debugPrint('❌ No valid stored user found');
        ref.read(userProvider.notifier).clearUser();
      }
    } catch (e) {
      debugPrint('💥 Error loading stored user: $e');
      await ApiService.clearAuthData();
      ref.read(userProvider.notifier).clearUser();
    }
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    return await ApiService.isAuthenticated();
  }
}

final authProvider = Provider<AuthProvider>((ref) => AuthProvider());