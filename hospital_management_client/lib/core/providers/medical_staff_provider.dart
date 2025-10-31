import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class MedicalStaffProvider extends StateNotifier<MedicalStaffState> {
  final Ref ref;
  final ApiService _apiService;

  CancelToken? _currentRequestToken;

  MedicalStaffProvider(this.ref)
      : _apiService = ApiService(),
        super(MedicalStaffState.initial());

  // Load all medical staff with filters
  Future<void> loadMedicalStaff({
    int page = 1,
    String? staffType,
    String? department,
    String? specialization,
    bool? isAvailable,
  }) async {
    try {
      _cancelPendingRequests();

      state = state.copyWith(isLoading: true, error: '');

      final params = <String, dynamic>{
        'page': page,
        'limit': 20,
      };

      if (staffType != null && staffType.isNotEmpty) {
        params['staff_type'] = staffType;
      }
      if (department != null && department.isNotEmpty) {
        params['department'] = department;
      }
      if (specialization != null && specialization.isNotEmpty) {
        params['specialization'] = specialization;
      }
      if (isAvailable != null) {
        params['is_available'] = isAvailable.toString();
      }

      final response = await _apiService.get('/medical-staff',
          params: params, cancelToken: _currentRequestToken);

      final responseData = response.data;
      final staffData = responseData['medical_staff'] as List? ?? [];
      final paginationData = responseData['pagination'] as Map<String, dynamic>? ?? {};

      final medicalStaff = staffData
          .map<MedicalStaff>((staffJson) => MedicalStaff.fromJson(staffJson))
          .toList();

      final pagination = Pagination.fromJson(paginationData);

      state = state.copyWith(
        medicalStaff: medicalStaff,
        pagination: pagination,
        isLoading: false,
        filters: state.filters.copyWith(
          staffType: staffType ?? '',
          department: department ?? '',
          specialization: specialization ?? '',
          isAvailable: isAvailable,
        ),
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading medical staff: ${e.toString()}',
      );
    }
  }

  // Load available medical staff for appointments
  Future<List<MedicalStaff>> loadAvailableMedicalStaff({
    required String staffType,
    String? date,
    String? department,
  }) async {
    try {
      final params = <String, dynamic>{
        'staff_type': staffType,
      };

      if (date != null && date.isNotEmpty) {
        params['date'] = date;
      }
      if (department != null && department.isNotEmpty) {
        params['department'] = department;
      }

      final response = await _apiService.get('/medical-staff/available', params: params);

      final staffData = response.data['medical_staff'] as List? ?? [];
      return staffData
          .map((staffJson) => MedicalStaff.fromJson(staffJson))
          .toList();
    } catch (e) {
      debugPrint('❌ Error loading available medical staff: $e');
      return [];
    }
  }
  Future<List<NurseService>> loadNurseServices({bool? isActive}) async {
  try {
    final params = <String, dynamic>{};
    if (isActive != null) {
      params['is_active'] = isActive.toString();
    }

    final response = await _apiService.get('/nurse-services', params: params);
    final servicesData = response.data['services'] as List? ?? [];
    
    return servicesData
        .map((serviceJson) => NurseService.fromJson(serviceJson))
        .toList();
  } catch (e) {
    debugPrint('❌ Error loading nurse services: $e');
    return [];
  }
}
// MedicalStaffProvider updates - Add these methods to the existing class

// Load all medical staff by type (without availability filtering)
Future<List<MedicalStaff>> loadAllMedicalStaffByType({
  required String staffType,
  String? department,
}) async {
  try {
    final params = <String, dynamic>{
      'staff_type': staffType,
    };

    if (department != null && department.isNotEmpty) {
      params['department'] = department;
    }

    final response = await _apiService.get('/medical-staff/all-by-type', params: params);

    final staffData = response.data['medical_staff'] as List? ?? [];
    return staffData
        .map((staffJson) => MedicalStaff.fromJson(staffJson))
        .toList();
  } catch (e) {
    debugPrint('❌ Error loading all medical staff by type: $e');
    return [];
  }
}

// Load staff availability including working days and hours
Future<Map<String, dynamic>> loadStaffAvailability(String staffId) async {
  try {
    final response = await _apiService.get('/medical-staff/$staffId/availability');
    return response.data;
  } catch (e) {
    debugPrint('❌ Error loading staff availability: $e');
    return {};
  }
}

// Load available days for a specific staff member
Future<List<String>> loadStaffAvailableDays(String staffId) async {
  try {
    final response = await _apiService.get('/medical-staff/$staffId/available-days');
    final daysData = response.data['available_days'] as List? ?? [];
    return daysData.map((day) => day.toString().toLowerCase()).toList();
  } catch (e) {
    debugPrint('❌ Error loading staff available days: $e');
    return [];
  }
}
  // Create medical staff
  Future<ApiResult<MedicalStaff>> createMedicalStaff(Map<String, dynamic> data) async {
    try {
      debugPrint('🌐 Creating medical staff: $data');

      // Validate required fields
      if (data['full_name'] == null || data['staff_type'] == null || data['employee_id'] == null) {
        return ApiResult.error('Full name, staff type, and employee ID are required');
      }

      final response = await _apiService.post('/medical-staff', data);

      debugPrint('✅ Medical staff created successfully: ${response.data}');

      final staff = MedicalStaff.fromJson(response.data['staff']);

      // Refresh staff list
      unawaited(loadMedicalStaff());

      return ApiResult.success(staff);
    } on DioException catch (e) {
      debugPrint('❌ Dio error creating medical staff: $e');
      
      String errorMessage = 'Error creating medical staff';

      if (e.response?.statusCode == 400) {
        final errorData = e.response?.data;
        if (errorData is Map<String, dynamic>) {
          errorMessage = errorData['error'] ?? 'Validation error';
        }
      } else if (e.response?.statusCode == 409) {
        errorMessage = 'Employee ID already exists';
      }

      return ApiResult.error(errorMessage);
    } catch (e) {
      debugPrint('❌ Unexpected error creating medical staff: $e');
      return ApiResult.error('Unexpected error: ${e.toString()}');
    }
  }

  // Update medical staff
  Future<ApiResult<MedicalStaff>> updateMedicalStaff(String staffId, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.put('/medical-staff/$staffId', data);
      final staff = MedicalStaff.fromJson(response.data['staff']);

      // Refresh staff list
      unawaited(loadMedicalStaff());

      return ApiResult.success(staff);
    } on DioException catch (e) {
      String errorMessage = 'Error updating medical staff';
      if (e.response?.statusCode == 400) {
        errorMessage = 'Validation error';
      } else if (e.response?.statusCode == 404) {
        errorMessage = 'Medical staff not found';
      }
      return ApiResult.error(errorMessage);
    } catch (e) {
      return ApiResult.error('Error updating medical staff: ${e.toString()}');
    }
  }

  // Delete medical staff
  Future<ApiResult<void>> deleteMedicalStaff(String staffId) async {
    try {
      await _apiService.delete('/medical-staff/$staffId');

      // Refresh staff list
      unawaited(loadMedicalStaff());

      return ApiResult.success(null);
    } on DioException catch (e) {
      String errorMessage = 'Error deleting medical staff';
      if (e.response?.statusCode == 404) {
        errorMessage = 'Medical staff not found';
      } else if (e.response?.statusCode == 400) {
        errorMessage = 'Cannot delete staff with active appointments';
      }
      return ApiResult.error(errorMessage);
    } catch (e) {
      return ApiResult.error('Error deleting medical staff: ${e.toString()}');
    }
  }

  // Get medical staff by ID
  Future<ApiResult<MedicalStaff>> getMedicalStaffById(String staffId) async {
    try {
      final response = await _apiService.get('/medical-staff/$staffId');
      final staff = MedicalStaff.fromJson(response.data['staff']);
      return ApiResult.success(staff);
    } on DioException catch (e) {
      String errorMessage = 'Error fetching medical staff';
      if (e.response?.statusCode == 404) {
        errorMessage = 'Medical staff not found';
      }
      return ApiResult.error(errorMessage);
    } catch (e) {
      return ApiResult.error('Error fetching medical staff: ${e.toString()}');
    }
  }

  // Load available doctors (convenience method)
  Future<List<MedicalStaff>> loadAvailableDoctors({String? date, String? department}) async {
    return loadAvailableMedicalStaff(
      staffType: 'doctor',
      date: date,
      department: department,
    );
  }

  // Load available nurses (convenience method)
  Future<List<MedicalStaff>> loadAvailableNurses({String? date, String? department}) async {
    return loadAvailableMedicalStaff(
      staffType: 'nurse',
      date: date,
      department: department,
    );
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

class MedicalStaffState {
  final List<MedicalStaff> medicalStaff;
  final Pagination? pagination;
  final bool isLoading;
  final String error;
  final MedicalStaffFilters filters;

  const MedicalStaffState({
    required this.medicalStaff,
    this.pagination,
    required this.isLoading,
    required this.error,
    required this.filters,
  });

  factory MedicalStaffState.initial() => const MedicalStaffState(
        medicalStaff: [],
        isLoading: false,
        error: '',
        filters: MedicalStaffFilters(),
      );

  MedicalStaffState copyWith({
    List<MedicalStaff>? medicalStaff,
    Pagination? pagination,
    bool? isLoading,
    String? error,
    MedicalStaffFilters? filters,
  }) {
    return MedicalStaffState(
      medicalStaff: medicalStaff ?? this.medicalStaff,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      filters: filters ?? this.filters,
    );
  }
}

class MedicalStaffFilters {
  final String staffType;
  final String department;
  final String specialization;
  final bool? isAvailable;

  const MedicalStaffFilters({
    this.staffType = '',
    this.department = '',
    this.specialization = '',
    this.isAvailable,
  });

  MedicalStaffFilters copyWith({
    String? staffType,
    String? department,
    String? specialization,
    bool? isAvailable,
  }) {
    return MedicalStaffFilters(
      staffType: staffType ?? this.staffType,
      department: department ?? this.department,
      specialization: specialization ?? this.specialization,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  bool get hasActiveFilters =>
      staffType.isNotEmpty ||
      department.isNotEmpty ||
      specialization.isNotEmpty ||
      isAvailable != null;
}

// Provider declarations
final medicalStaffProvider =
    StateNotifierProvider<MedicalStaffProvider, MedicalStaffState>((ref) {
  return MedicalStaffProvider(ref);
});

final availableDoctorsProvider =
    FutureProvider.family<List<MedicalStaff>, String?>((ref, date) async {
  return ref
      .read(medicalStaffProvider.notifier)
      .loadAvailableDoctors(date: date);
});

final availableNursesProvider =
    FutureProvider.family<List<MedicalStaff>, String?>((ref, date) async {
  return ref
      .read(medicalStaffProvider.notifier)
      .loadAvailableNurses(date: date);
});

class ApiResult<T> {
  final T? data;
  final String error;
  final bool isSuccess;

  ApiResult.success(this.data)
      : error = '',
        isSuccess = true;

  ApiResult.error(this.error)
      : data = null,
        isSuccess = false;
}