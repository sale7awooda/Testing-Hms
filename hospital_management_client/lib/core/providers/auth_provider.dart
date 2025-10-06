import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hospital_management_client/core/services/api_service.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';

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
      final response = await _apiService.post('/auth/login', {
        'username': username,
        'password': password,
      });
      
      if (response.data['token'] != null && response.data['user'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', response.data['token']);
        await prefs.setString('user', json.encode(response.data['user']));
        
        // Set user in provider
        final user = User.fromJson(response.data['user']);
        ref.read(userProvider.notifier).setUser(user);
        
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  Future<void> logout(WidgetRef ref) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    
    // Clear user from provider
    ref.read(userProvider.notifier).clearUser();
  }

  Future<void> loadStoredUser(WidgetRef ref) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user');
      final token = prefs.getString('token');
      
      if (userJson != null && token != null) {
        final user = User.fromJson(json.decode(userJson));
        ref.read(userProvider.notifier).setUser(user);
      }
    } catch (e) {
      // Clear invalid stored data
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('user');
    }
  }
}

final authProvider = Provider<AuthProvider>((ref) => AuthProvider());