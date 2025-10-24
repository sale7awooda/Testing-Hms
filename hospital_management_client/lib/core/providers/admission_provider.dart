import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import '../models/admission_model.dart';
import '../services/api_service.dart';

class AdmissionProvider extends StateNotifier<AdmissionState> {
  final Ref ref;
  final ApiService _apiService;
  
  CancelToken? _currentRequestToken;

  AdmissionProvider(this.ref) 
    : _apiService = ApiService(),
      super(AdmissionState.initial());

  Future<void> loadAdmissions({int page = 1, String status = '', String search = ''}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoading: true, error: '');

      final response = await _apiService.get('/admissions', params: {
        'page': page,
        'limit': 10,
        'status': status,
        'search': search,
      }, cancelToken: _currentRequestToken);

      final admissionsResponse = AdmissionsResponse.fromJson(response.data);

      state = state.copyWith(
        admissions: admissionsResponse.admissions,
        pagination: admissionsResponse.pagination,
        isLoading: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading admissions: ${e.toString()}',
      );
    }
  }

  Future<ApiResult<Admission>> createAdmission(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/admissions', data);
      final admission = Admission.fromJson(response.data['admission']);
      
      // Reload admissions in background
      unawaited(loadAdmissions());
      
      return ApiResult.success(admission);
    } catch (e) {
      return ApiResult.error('Error creating admission: ${e.toString()}');
    }
  }

  Future<ApiResult<Admission>> dischargePatient(int admissionId, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.put('/admissions/$admissionId/discharge', data);
      final admission = Admission.fromJson(response.data['admission']);
      
      unawaited(loadAdmissions());
      
      return ApiResult.success(admission);
    } catch (e) {
      return ApiResult.error('Error discharging patient: ${e.toString()}');
    }
  }

  Future<ApiResult<AdmissionStats>> loadAdmissionStats() async {
    try {
      final response = await _apiService.get('/admissions/stats');
      final stats = AdmissionStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading admission stats: ${e.toString()}');
    }
  }

  void _cancelPendingRequests() {
    _currentRequestToken?.cancel();
    _currentRequestToken = CancelToken();
  }

  bool _isRequestCancelled(dynamic error) {
    return error is DioException && error.type == DioExceptionType.cancel;
  }

  @override
  void dispose() {
    _currentRequestToken?.cancel();
    super.dispose();
  }
}

class AdmissionState {
  final List<Admission> admissions;
  final Pagination? pagination;
  final bool isLoading;
  final String error;

  const AdmissionState({
    required this.admissions,
    this.pagination,
    required this.isLoading,
    required this.error,
  });

  factory AdmissionState.initial() => const AdmissionState(
    admissions: [],
    isLoading: false,
    error: '',
  );

  AdmissionState copyWith({
    List<Admission>? admissions,
    Pagination? pagination,
    bool? isLoading,
    String? error,
  }) {
    return AdmissionState(
      admissions: admissions ?? this.admissions,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final admissionProvider = StateNotifierProvider<AdmissionProvider, AdmissionState>((ref) {
  return AdmissionProvider(ref);
});

final admissionStatsProvider = FutureProvider<AdmissionStats>((ref) async {
  final result = await ref.read(admissionProvider.notifier).loadAdmissionStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});