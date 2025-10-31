// core/services/api_service.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  late Dio _dio;

  // IMPORTANT: Update this to match your server's IP address
  // For development, use your computer's IP address, not localhost
  // static const String baseUrl = 'http://10.37.58.161:5001/api'; // Change to your computer's IP
  static const String baseUrl = 'http://localhost:5001/api';
  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        debugPrint('🌐 API Request: ${options.method} ${options.uri}');

        // Add authorization header
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
          debugPrint('🔑 Token added to request: ${token.substring(0, 20)}...');
        } else {
          debugPrint('⚠️ No token found for request');
        }

        if (options.data != null) {
          debugPrint('📦 Request data: ${options.data}');
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint(
            '✅ API Response: ${response.statusCode} ${response.requestOptions.path}');
        debugPrint(
            '📊 Response data length: ${response.data.toString().length} chars');
        return handler.next(response);
      },
      onError: (error, handler) async {
        debugPrint('❌ API Error: ${error.type} - ${error.message}');

        if (error.response != null) {
          debugPrint('📋 Error Status: ${error.response?.statusCode}');
          debugPrint('📋 Error Data: ${error.response?.data}');
        }

        if (error.response?.statusCode == 401) {
          debugPrint('🚫 Unauthorized access detected');
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('token');
          await prefs.remove('user');
          debugPrint('🗑️ Cleared stored authentication data');
        }

        return handler.next(error);
      },
    ));
  }

  Future<Response> get(String path,
      {Map<String, dynamic>? params, CancelToken? cancelToken}) async {
    try {
      final response = await _dio.get(path, queryParameters: params);
      return response;
    } catch (e) {
      debugPrint('❌ GET request failed: $e');
      rethrow;
    }
  }

  Future<Response> post(String path, dynamic data) async {
    try {
      final response = await _dio.post(path, data: data);
      return response;
    } catch (e) {
      debugPrint('❌ POST request failed: $e');
      rethrow;
    }
  }

  Future<Response> put(String path, dynamic data) async {
    try {
      final response = await _dio.put(path, data: data);
      return response;
    } catch (e) {
      debugPrint('❌ PUT request failed: $e');
      rethrow;
    }
  }

  Future<Response> delete(String path) async {
    try {
      final response = await _dio.delete(path);
      return response;
    } catch (e) {
      debugPrint('❌ DELETE request failed: $e');
      rethrow;
    }
  }

  // Helper method to check authentication status
  static Future<bool> isAuthenticated() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  // Helper method to get current token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Helper to clear authentication data
  static Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }
}
