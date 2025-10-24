import 'dart:async';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

// Constants
const _searchDebounceMs = 300;
const _statsCacheTimeoutMinutes = 5;

class PatientProvider extends StateNotifier<PatientState> {
  final Ref ref;
  final ApiService _apiService;
  
  Timer? _searchTimer;
  CancelToken? _currentRequestToken;

  // Cache management
  Map<String, int> _totalStatsCache = _initialStats;
  DateTime? _lastTotalStatsUpdate;

  static const _initialStats = {
    'total': 0,
    'inpatient': 0,
    'outpatient': 0,
    'emergency': 0,
  };

  PatientProvider(this.ref) 
    : _apiService = ApiService(),
      super(PatientState.initial());

  // Public API - Enhanced with better state management
Future<void> loadPatients({int page = 1, String search = '', bool refresh = false}) async {
  try {
    _cancelPendingRequests();
    
    debugPrint('🔄 Loading patients - Page: $page, Search: "$search", Refresh: $refresh');

    state = state.copyWith(
      isLoading: true, 
      error: '',
      currentPage: page,
      searchQuery: search,
    );

    if (!await _checkAuthentication()) return;

    final response = await _apiService.get('/patients', params: {
      'page': page,
      'limit': 10,
      'search': search,
    }, cancelToken: _currentRequestToken);

    final patientsResponse = PatientsResponse.fromJson(response.data);

    // Handle pagination - if refresh is true, replace the list, otherwise append
    final List<Patient> updatedPatients = (page > 1 && !refresh) 
        ? [...state.patients, ...patientsResponse.patients]
        : patientsResponse.patients;

    state = state.copyWith(
      patients: updatedPatients,
      pagination: patientsResponse.pagination,
      isLoading: false,
      hasMore: patientsResponse.pagination.page < patientsResponse.pagination.pages,
    );

    debugPrint('✅ Loaded ${patientsResponse.patients.length} patients (Total: ${updatedPatients.length})');
  } catch (e) {
    if (_isRequestCancelled(e)) return;
    _handleError('Loading patients', e);
  }
}
  Future<Map<String, int>> loadTotalStats() async {
    try {
      debugPrint('📊 Loading total patient statistics');
      
      final response = await _apiService.get('/patients/stats/total');
      
      final stats = _parseStatsResponse(response.data);
      _updateStatsCache(stats);
      
      debugPrint('✅ Total stats loaded: $stats');
      return stats;
    } catch (e) {
      debugPrint('❌ Error loading total stats: $e');
      return _getFallbackStats();
    }
  }

  void searchPatients(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: _searchDebounceMs), () {
      loadPatients(search: query);
    });
  }

  Future<ApiResult<Patient>> createPatient(Patient patient) async {
    try {
      debugPrint('👤 Creating patient: ${patient.fullName}');
      
      if (!await _checkAuthentication()) {
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.post('/patients', patient.toJson());

      if (response.statusCode == 201) {
        final createdPatient = Patient.fromJson(response.data['patient']);
        
        // Add to current state and reload first page to ensure consistency
        final updatedPatients = [createdPatient, ...state.patients];
        
        state = state.copyWith(
          patients: updatedPatients,
        );

        // Reload stats in background
        unawaited(loadTotalStats());
        
        debugPrint('✅ Patient created successfully: ${createdPatient.patientId}');
        return ApiResult.success(createdPatient);
      } else {
        return ApiResult.error('Server returned ${response.statusCode}');
      }
    } catch (e) {
      final errorMessage = _getErrorMessage(e);
      debugPrint('❌ Create patient error: $errorMessage');
      return ApiResult.error(errorMessage);
    }
  }

  Future<ApiResult<Patient>> updatePatient(int id, Patient patient) async {
    try {
      debugPrint('✏️ Updating patient ID: $id');
      
      if (!await _checkAuthentication()) {
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.put('/patients/$id', patient.toJson());

      if (response.statusCode == 200) {
        final updatedPatient = Patient.fromJson(response.data['patient']);
        
        // Update patient in current state
        final updatedPatients = state.patients.map((p) => 
          p.id == id ? updatedPatient : p
        ).toList();
        
        state = state.copyWith(
          patients: updatedPatients,
        );

        debugPrint('✅ Patient updated successfully: ${updatedPatient.patientId}');
        return ApiResult.success(updatedPatient);
      } else {
        return ApiResult.error('Server returned ${response.statusCode}');
      }
    } catch (e) {
      final errorMessage = _getErrorMessage(e);
      debugPrint('❌ Update patient error: $errorMessage');
      return ApiResult.error(errorMessage);
    }
  }

Future<ApiResult<bool>> deletePatient(int id) async {
  try {
    // Set deleting state
    state = state.copyWith(isDeleting: true);
    
    debugPrint('🗑️ Deleting patient ID: $id');
    
    if (!await _checkAuthentication()) {
      state = state.copyWith(isDeleting: false);
      return const ApiResult.error('Authentication required');
    }

    final response = await _apiService.delete('/patients/$id');

    if (response.statusCode == 200) {
      // Remove patient from current state
      final updatedPatients = state.patients.where((p) => p.id != id).toList();
      
      state = state.copyWith(
        patients: updatedPatients,
        isDeleting: false,
      );

      // Reload stats in background
      unawaited(loadTotalStats());
      
      debugPrint('✅ Patient deleted successfully: ID $id');
      return const ApiResult.success(true);
    } else {
      state = state.copyWith(isDeleting: false);
      return ApiResult.error('Server returned ${response.statusCode}');
    }
  } catch (e) {
    final errorMessage = _getErrorMessage(e);
    debugPrint('❌ Delete patient error: $errorMessage');
    state = state.copyWith(isDeleting: false);
    return ApiResult.error(errorMessage);
  }
}
  // Enhanced cache management
  Map<String, int> getCachedTotalStats() {
    if (_isCacheStale) {
      return _calculateStatsFromCurrentPatients();
    }
    return _totalStatsCache;
  }

  bool get _isCacheStale {
    return _lastTotalStatsUpdate == null || 
        DateTime.now().difference(_lastTotalStatsUpdate!).inMinutes > _statsCacheTimeoutMinutes;
  }

  void _updateStatsCache(Map<String, int> stats) {
    _totalStatsCache = stats;
    _lastTotalStatsUpdate = DateTime.now();
  }

  // Patient selection management
  void selectPatient(Patient? patient) {
    state = state.copyWith(selectedPatient: patient);
  }

  void clearSelection() {
    state = state.copyWith(selectedPatient: null);
  }

  // Refresh all data
  Future<void> refreshAllData() async {
    await Future.wait([
      loadPatients(page: 1, search: state.searchQuery),
      loadTotalStats(),
    ]);
  }

  // Private helpers
  void _cancelPendingRequests() {
    _currentRequestToken?.cancel();
    _currentRequestToken = CancelToken();
  }

  Future<bool> _checkAuthentication() async {
    final isAuthenticated = await ApiService.isAuthenticated();
    if (!isAuthenticated) {
      state = state.copyWith(
        isLoading: false,
        error: 'authentication_required'.tr(),
      );
      return false;
    }
    return true;
  }

  bool _isRequestCancelled(dynamic error) {
    return error is DioException && error.type == DioExceptionType.cancel;
  }

  void _handleError(String operation, dynamic error) {
    debugPrint('❌ Error $operation: $error');
    final errorMessage = _getErrorMessage(error);
    
    state = state.copyWith(
      isLoading: false,
      error: errorMessage,
    );
  }

  Map<String, int> _parseStatsResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw FormatException('Invalid stats response format');
    }

    return {
      'total': _safeParseInt(data['total']),
      'inpatient': _safeParseInt(data['inpatient']),
      'outpatient': _safeParseInt(data['outpatient']),
      'emergency': _safeParseInt(data['emergency']),
    };
  }

  int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  Map<String, int> _getFallbackStats() {
    return state.patients.isNotEmpty 
        ? _calculateStatsFromCurrentPatients()
        : _initialStats;
  }

  Map<String, int> _calculateStatsFromCurrentPatients() {
    final patients = state.patients;
    
    return {
      'total': patients.length,
      'inpatient': patients.where((p) => p.type == 'inpatient').length,
      'outpatient': patients.where((p) => p.type == 'outpatient').length,
      'emergency': patients.where((p) => p.type == 'emergency').length,
    };
  }

  String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'connection_timeout'.tr();
        case DioExceptionType.badResponse:
          return _handleBadResponse(error);
        case DioExceptionType.cancel:
          return 'request_cancelled'.tr();
        case DioExceptionType.unknown:
          return 'network_error'.tr();
        default:
          return 'unexpected_error'.tr();
      }
    }
    
    // Handle specific error messages from server
    if (error.toString().contains('Patient ID conflict')) {
      return 'patient_id_conflict_try_again'.tr();
    }
    
    if (error.toString().contains('SQLITE_CONSTRAINT')) {
      return 'database_constraint_error'.tr();
    }
    
    return 'An error occurred: ${error.toString()}';
  }

  String _handleBadResponse(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;
    
    // Try to extract server error message
    String serverMessage = '';
    if (responseData is Map<String, dynamic>) {
      serverMessage = responseData['error']?.toString() ?? '';
    }
    
    switch (statusCode) {
      case 400:
        return serverMessage.isNotEmpty ? serverMessage : 'bad_request'.tr();
      case 401:
        return 'authentication_failed'.tr();
      case 403:
        return 'permission_denied'.tr();
      case 404:
        return 'resource_not_found'.tr();
      case 409:
        return 'patient_id_conflict_try_again'.tr();
      case 500:
        debugPrint('🚨 Server error details: $responseData');
        return serverMessage.isNotEmpty ? serverMessage : 'server_error'.tr();
      default:
        return 'server_error_code'.tr(args: [statusCode.toString()]);
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _currentRequestToken?.cancel();
    super.dispose();
  }
}

// Enhanced State management
class PatientState {
  final List<Patient> patients;
  final Patient? selectedPatient;
  final Pagination? pagination;
  final bool isLoading;
  final bool isDeleting; // Add this
  final String error;
  final int currentPage;
  final String searchQuery;
  final bool hasMore;

  const PatientState({
    required this.patients,
    this.selectedPatient,
    this.pagination,
    required this.isLoading,
    required this.isDeleting, // Add this
    required this.error,
    required this.currentPage,
    this.searchQuery = '',
    this.hasMore = false,
  });

  factory PatientState.initial() => const PatientState(
    patients: [],
    isLoading: false,
    isDeleting: false, // Add this
    error: '',
    currentPage: 1,
    searchQuery: '',
    hasMore: false,
  );

  PatientState copyWith({
    List<Patient>? patients,
    Patient? selectedPatient,
    Pagination? pagination,
    bool? isLoading,
    bool? isDeleting, // Add this
    String? error,
    int? currentPage,
    String? searchQuery,
    bool? hasMore,
  }) {
    return PatientState(
      patients: patients ?? this.patients,
      selectedPatient: selectedPatient ?? this.selectedPatient,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      isDeleting: isDeleting ?? this.isDeleting, // Add this
      error: error ?? this.error,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}
// Enhanced Result wrapper
class ApiResult<T> {
  final T? data;
  final String error;
  final bool isSuccess;

  const ApiResult.success(this.data)
      : error = '',
        isSuccess = true;

  const ApiResult.error(this.error)
      : data = null,
        isSuccess = false;

  bool get hasError => error.isNotEmpty;
  
  // Helper methods for better handling
  void onSuccess(void Function(T data) callback) {
    if (isSuccess && data != null) {
      callback(data as T);
    }
  }
  
  void onError(void Function(String error) callback) {
    if (hasError) {
      callback(error);
    }
  }
}

// Enhanced Providers
final patientProvider = StateNotifierProvider<PatientProvider, PatientState>((ref) {
  return PatientProvider(ref);
});

final patientStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  return ref.read(patientProvider.notifier).loadTotalStats();
});

final selectedPatientProvider = Provider<Patient?>((ref) {
  return ref.watch(patientProvider).selectedPatient;
});