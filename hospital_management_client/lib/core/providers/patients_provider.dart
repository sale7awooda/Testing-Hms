import 'dart:async';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

// Constants
const _searchDebounceMs = 300;
const _statsCacheTimeoutMinutes = 5;
const _defaultPageLimit = 10;

// Provider Definitions
final patientProvider =
    StateNotifierProvider<PatientProvider, PatientState>((ref) {
  return PatientProvider(ref);
});

final patientStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  return ref.read(patientProvider.notifier).loadTotalStats();
});

final selectedPatientProvider = Provider<Patient?>((ref) {
  return ref.watch(patientProvider.select((state) => state.selectedPatient));
});

final patientListProvider = Provider<List<Patient>>((ref) {
  return ref.watch(patientProvider.select((state) => state.patients));
});

// Enhanced Patient Provider
class PatientProvider extends StateNotifier<PatientState> {
  // ignore: unused_field
  final Ref _ref;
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

  PatientProvider(this._ref)
      : _apiService = ApiService(),
        super(PatientState.initial());

  // ========== PUBLIC API ==========

  /// Load patients with pagination and search
  Future<void> loadPatients({
    int page = 1,
    String search = '',
    bool refresh = false,
    int limit = _defaultPageLimit,
  }) async {
    try {
      _cancelPendingRequests();

      debugPrint(
          '🔄 Loading patients - Page: $page, Search: "$search", Refresh: $refresh');

      state = state.copyWith(
        isLoading: true,
        error: '',
        currentPage: page,
        searchQuery: search,
      );

      if (!await _checkAuthentication()) return;

      final response = await _apiService.get('/patients',
          params: {
            'page': page,
            'limit': limit,
            'search': search,
          },
          cancelToken: _currentRequestToken);

      final patientsResponse = PatientsResponse.fromJson(response.data);

      final updatedPatients = _mergePatients(
        current: state.patients,
        newPatients: patientsResponse.patients,
        page: page,
        refresh: refresh,
      );

      state = state.copyWith(
        patients: updatedPatients,
        pagination: patientsResponse.pagination,
        isLoading: false,
        hasMore: patientsResponse.pagination.page <
            patientsResponse.pagination.pages,
      );

      debugPrint(
          '✅ Loaded ${patientsResponse.patients.length} patients (Total: ${updatedPatients.length})');
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      _handleError('Loading patients', e);
    }
  }

  /// Load total statistics with caching
  Future<Map<String, int>> loadTotalStats() async {
    try {
      // Return cached data if still valid
      if (!_isCacheStale) {
        return _totalStatsCache;
      }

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

  /// Search patients with debouncing
  void searchPatients(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: _searchDebounceMs), () {
      loadPatients(search: query, refresh: true);
    });
  }

  /// Get patient by ID - tries local cache first, then API
  Future<ApiResult<Patient>> getPatientById(int id) async {
    try {
      // First try to find in local state
      final localPatient = state.patients.firstWhere(
        (p) => p.id == id,
        orElse: () => Patient(
            id: id,
            patientId: 'patientId',
            fullName: 'fullName',
            phone: 'phone',
            address: 'address',
            age: 0,
            gender: 'gender',
            type: 'type',
            hasInsurance: false,
            createdAt: DateTime.now()),
      );

      if (localPatient.id != 0) {
        return ApiResult.success(localPatient);
      }

      // If not found locally, fetch from API
      debugPrint('🔍 Patient not found locally, fetching from API: $id');

      if (!await _checkAuthentication()) {
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.get('/patients/$id');

      if (response.statusCode == 200) {
        final patient = Patient.fromJson(response.data);
        _addPatientToState(patient);
        return ApiResult.success(patient);
      } else {
        return ApiResult.error('Patient not found');
      }
    } catch (e) {
      final errorMessage = _getErrorMessage(e);
      debugPrint('❌ Get patient by ID error: $errorMessage');
      return ApiResult.error(errorMessage);
    }
  }

  /// Create new patient
  Future<ApiResult<Patient>> createPatient(Patient patient) async {
    try {
      debugPrint('👤 Creating patient: ${patient.fullName}');

      if (!await _checkAuthentication()) {
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.post('/patients', patient.toJson());

      if (response.statusCode == 201) {
        final createdPatient = Patient.fromJson(response.data['patient']);

        _addPatientToState(createdPatient);
        await _invalidateStatsCache();

        debugPrint(
            '✅ Patient created successfully: ${createdPatient.patientId}');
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

  /// Update existing patient
  Future<ApiResult<Patient>> updatePatient(int id, Patient patient) async {
    try {
      debugPrint('✏️ Updating patient ID: $id');

      if (!await _checkAuthentication()) {
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.put('/patients/$id', patient.toJson());

      if (response.statusCode == 200) {
        final updatedPatient = Patient.fromJson(response.data['patient']);

        _updatePatientInState(updatedPatient);

        debugPrint(
            '✅ Patient updated successfully: ${updatedPatient.patientId}');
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

  /// Delete patient
  Future<ApiResult<bool>> deletePatient(int id) async {
    try {
      state = state.copyWith(isDeleting: true);

      debugPrint('🗑️ Deleting patient ID: $id');

      if (!await _checkAuthentication()) {
        state = state.copyWith(isDeleting: false);
        return const ApiResult.error('Authentication required');
      }

      final response = await _apiService.delete('/patients/$id');

      if (response.statusCode == 200) {
        _removePatientFromState(id);
        await _invalidateStatsCache();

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

  /// Patient selection management
  void selectPatient(Patient? patient) {
    state = state.copyWith(selectedPatient: patient);
  }

  void clearSelection() {
    state = state.copyWith(selectedPatient: null);
  }

  /// Refresh all data
  Future<void> refreshAllData() async {
    await Future.wait([
      loadPatients(page: 1, search: state.searchQuery, refresh: true),
      loadTotalStats(),
    ]);
  }

  /// Get cached statistics
  Map<String, int> getCachedTotalStats() {
    if (_isCacheStale) {
      return _calculateStatsFromCurrentPatients();
    }
    return _totalStatsCache;
  }

  // ========== PRIVATE HELPERS ==========

  /// Merge patients based on pagination strategy
  List<Patient> _mergePatients({
    required List<Patient> current,
    required List<Patient> newPatients,
    required int page,
    required bool refresh,
  }) {
    if (refresh || page == 1) {
      return newPatients;
    } else {
      return [...current, ...newPatients];
    }
  }

  /// Add patient to state
  void _addPatientToState(Patient patient) {
    final updatedPatients = [patient, ...state.patients];
    state = state.copyWith(patients: updatedPatients);
  }

  /// Update patient in state
  void _updatePatientInState(Patient updatedPatient) {
    final updatedPatients = state.patients
        .map((p) => p.id == updatedPatient.id ? updatedPatient : p)
        .toList();

    state = state.copyWith(patients: updatedPatients);
  }

  /// Remove patient from state
  void _removePatientFromState(int id) {
    final updatedPatients = state.patients.where((p) => p.id != id).toList();
    state = state.copyWith(
      patients: updatedPatients,
      isDeleting: false,
    );
  }

  /// Cancel pending requests
  void _cancelPendingRequests() {
    _currentRequestToken?.cancel();
    _currentRequestToken = CancelToken();
  }

  /// Check authentication status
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

  /// Check if request was cancelled
  bool _isRequestCancelled(dynamic error) {
    return error is DioException && error.type == DioExceptionType.cancel;
  }

  /// Handle errors consistently
  void _handleError(String operation, dynamic error) {
    if (_isRequestCancelled(error)) return;

    debugPrint('❌ Error $operation: $error');
    final errorMessage = _getErrorMessage(error);

    state = state.copyWith(
      isLoading: false,
      error: errorMessage,
    );
  }

  /// Parse statistics response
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

  /// Safe integer parsing
  int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  /// Get fallback statistics
  Map<String, int> _getFallbackStats() {
    return state.patients.isNotEmpty
        ? _calculateStatsFromCurrentPatients()
        : _initialStats;
  }

  /// Calculate statistics from current patients
  Map<String, int> _calculateStatsFromCurrentPatients() {
    final patients = state.patients;

    return {
      'total': patients.length,
      'inpatient': patients.where((p) => p.type == 'inpatient').length,
      'outpatient': patients.where((p) => p.type == 'outpatient').length,
      'emergency': patients.where((p) => p.type == 'emergency').length,
    };
  }

  /// Invalidate cache
  Future<void> _invalidateStatsCache() async {
    _lastTotalStatsUpdate = null;
    // Optionally reload stats in background
    unawaited(loadTotalStats());
  }

  /// Update cache
  void _updateStatsCache(Map<String, int> stats) {
    _totalStatsCache = stats;
    _lastTotalStatsUpdate = DateTime.now();
  }

  /// Check if cache is stale
  bool get _isCacheStale {
    return _lastTotalStatsUpdate == null ||
        DateTime.now().difference(_lastTotalStatsUpdate!).inMinutes >
            _statsCacheTimeoutMinutes;
  }

  /// Get user-friendly error message
  String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      return _handleDioError(error);
    }

    // Handle specific error patterns
    if (error.toString().contains('Patient ID conflict')) {
      return 'patient_id_conflict_try_again'.tr();
    }

    if (error.toString().contains('SQLITE_CONSTRAINT')) {
      return 'database_constraint_error'.tr();
    }

    return 'unexpected_error'.tr();
  }

  /// Handle Dio-specific errors
  String _handleDioError(DioException error) {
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

  /// Handle bad response errors
  String _handleBadResponse(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    final serverMessage = _extractServerMessage(responseData);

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

  /// Extract server message from response
  String _extractServerMessage(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData['error']?.toString() ??
          responseData['message']?.toString() ??
          '';
    }
    return '';
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _currentRequestToken?.cancel();
    super.dispose();
  }
}

// Enhanced State Management
class PatientState {
  final List<Patient> patients;
  final Patient? selectedPatient;
  final Pagination? pagination;
  final bool isLoading;
  final bool isDeleting;
  final String error;
  final int currentPage;
  final String searchQuery;
  final bool hasMore;

  const PatientState({
    required this.patients,
    this.selectedPatient,
    this.pagination,
    required this.isLoading,
    required this.isDeleting,
    required this.error,
    required this.currentPage,
    this.searchQuery = '',
    this.hasMore = false,
  });

  factory PatientState.initial() => const PatientState(
        patients: [],
        isLoading: false,
        isDeleting: false,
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
    bool? isDeleting,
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
      isDeleting: isDeleting ?? this.isDeleting,
      error: error ?? this.error,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is PatientState &&
        listEquals(other.patients, patients) &&
        other.selectedPatient == selectedPatient &&
        other.pagination == pagination &&
        other.isLoading == isLoading &&
        other.isDeleting == isDeleting &&
        other.error == error &&
        other.currentPage == currentPage &&
        other.searchQuery == searchQuery &&
        other.hasMore == hasMore;
  }

  @override
  int get hashCode {
    return Object.hash(
      patients.hashCode,
      selectedPatient,
      pagination,
      isLoading,
      isDeleting,
      error,
      currentPage,
      searchQuery,
      hasMore,
    );
  }
}

// Enhanced Result Wrapper with better type safety
class ApiResult<T> {
  final T? _data;
  final String _error;
  final bool _isSuccess;

  const ApiResult.success(T data)
      : _data = data,
        _error = '',
        _isSuccess = true;

  const ApiResult.error(String error)
      : _data = null,
        _error = error,
        _isSuccess = false;

  bool get isSuccess => _isSuccess;
  bool get hasError => !_isSuccess;
  T get data => _data!;
  String get error => _error;

  /// Transform result to different type
  ApiResult<R> map<R>(R Function(T data) transform) {
    if (isSuccess) {
      return ApiResult.success(transform(_data as T));
    } else {
      return ApiResult.error(_error);
    }
  }

  /// Execute callback based on result
  void fold({
    required void Function(T data) onSuccess,
    required void Function(String error) onError,
  }) {
    if (isSuccess) {
      onSuccess(_data as T);
    } else {
      onError(_error);
    }
  }
}

// Extension for Patient model
extension PatientExtensions on Patient {
  static Patient empty() => Patient(
        id: 0,
        patientId: '',
        fullName: '',
        phone: '',
        address: '',
        hasInsurance: false,
        age: 0,
        gender: 'male',
        type: 'outpatient',
        createdAt: DateTime.now(),
      );

  bool get isEmpty => id == 0;
  bool get isNotEmpty => id != 0;
}
