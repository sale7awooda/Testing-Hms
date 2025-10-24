// core/providers/auth_provider.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class AuthProvider {
  final ApiService _apiService = ApiService();
  
  bool get isLoggedIn {
    final token = _getToken();
    return token != null && token.isNotEmpty;
  }
  
  String? _getToken() {
    // Token retrieval is handled by API service interceptor
    return null;
  }
  
  Future<bool> login(String username, String password, WidgetRef ref) async {
    try {
      debugPrint('🔐 Attempting login for user: $username');
      
      final response = await _apiService.post('/auth/login', {
        'username': username,
        'password': password,
      });
      
      debugPrint('📥 Login response received: ${response.statusCode}');
      debugPrint('📦 Response data: ${response.data}');
      
      if (response.data['token'] != null && response.data['user'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', response.data['token']);
        await prefs.setString('user', json.encode(response.data['user']));
        
        // Set user in provider
        final user = User.fromJson(response.data['user']);
        ref.read(userProvider.notifier).setUser(user);
        
        debugPrint('✅ Login successful for user: ${user.username}');
        debugPrint('🎯 User role: ${user.role}');
        debugPrint('🔑 Token stored: ${response.data['token']?.substring(0, 20)}...');
        return true;
      } else {
        debugPrint('❌ Login failed: No token or user in response');
        debugPrint('   Token present: ${response.data['token'] != null}');
        debugPrint('   User present: ${response.data['user'] != null}');
        return false;
      }
    } catch (e) {
      debugPrint('💥 Login error: $e');
      if (e is DioException) {
        debugPrint('📡 Dio error details:');
        debugPrint('   Status: ${e.response?.statusCode}');
        debugPrint('   Message: ${e.response?.statusMessage}');
        debugPrint('   Data: ${e.response?.data}');
      }
      return false;
    }
  }
  
  Future<void> logout(WidgetRef ref) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    
    // Clear user from provider
    ref.read(userProvider.notifier).clearUser();
    
    debugPrint('👋 User logged out');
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
        debugPrint('   User JSON: ${userJson != null}');
        debugPrint('   Token: ${token != null && token.isNotEmpty}');
        ref.read(userProvider.notifier).clearUser();
      }
    } catch (e) {
      debugPrint('💥 Error loading stored user: $e');
      // Clear invalid stored data
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('user');
      ref.read(userProvider.notifier).clearUser();
    }
  }
}

final authProvider = Provider<AuthProvider>((ref) => AuthProvider());