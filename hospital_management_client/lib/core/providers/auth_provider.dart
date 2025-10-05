import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class AuthProvider {
  final ApiService _apiService = ApiService();
  
  bool get isLoggedIn {
    final token = _getToken();
    return token != null && token.isNotEmpty;
  }
  
  String? _getToken() {
    // Implement token retrieval from shared preferences
    return null;
  }
  
  Future<bool> login(String username, String password) async {
    try {
      final response = await _apiService.post('/auth/login', {
        'username': username,
        'password': password,
      });
      
      if (response.data['token'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', response.data['token']);
        await prefs.setString('user', json.encode(response.data['user']));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }
}

final authProvider = Provider<AuthProvider>((ref) => AuthProvider());