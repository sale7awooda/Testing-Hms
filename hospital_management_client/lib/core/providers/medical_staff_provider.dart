// // lib/core/providers/medical_staff_provider.dart - NEW UNIFIED PROVIDER
// import 'dart:async';
// import 'package:dio/dio.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../models/medical_staff_model.dart';
// import '../services/api_service.dart';

// class MedicalStaffProvider extends StateNotifier<MedicalStaffState> {
//   final Ref ref;
//   final ApiService _apiService;

//   CancelToken? _currentRequestToken;

//   MedicalStaffProvider(this.ref)
//       : _apiService = ApiService(),
//         super(MedicalStaffState.initial());

//   // Load all medical staff with filters
//   Future<void> loadMedicalStaff({
//     String? staffType,
//     String? department,
//     bool? isAvailable,
//     String? specialization,
//   }) async {
//     try {
//       _cancelPendingRequests();

//       state = state.copyWith(isLoading: true, error: '');

//       final params = <String, dynamic>{};

//       if (staffType != null && staffType.isNotEmpty) {
//         params['staff_type'] = staffType;
//       }
//       if (department != null && department.isNotEmpty) {
//         params['department'] = department;
//       }
//       if (isAvailable != null) {
//         params['is_available'] = isAvailable.toString();
//       }
//       if (specialization != null && specialization.isNotEmpty) {
//         params['specialization'] = specialization;
//       }

//       final response = await _apiService.get('/medical-staff',
//           params: params,
//           cancelToken: _currentRequestToken);

//       final staffResponse = MedicalStaffResponse.fromJson(response.data);

//       state = state.copyWith(
//         medicalStaff: staffResponse.medicalStaff,
//         isLoading: false,
//         filters: state.filters.copyWith(
//           staffType: staffType ?? '',
//           department: department ?? '',
//           isAvailable: isAvailable,
//           specialization: specialization ?? '',
//         ),
//       );
//     } catch (e) {
//       if (_isRequestCancelled(e)) return;
//       state = state.copyWith(
//         isLoading: false,
//         error: 'Error loading medical staff: ${e.toString()}',
//       );
//     }
//   }

//   // Load available medical staff for appointments
//   Future<List<MedicalStaff>> loadAvailableMedicalStaff({
//     required String staffType,
//     String? date,
//   }) async {
//     try {
//       final params = <String, dynamic>{
//         'staff_type': staffType,
//       };

//       if (date != null && date.isNotEmpty) {
//         params['date'] = date;
//       }

//       final response = await _apiService.get('/medical-staff/available', params: params);
      
//       final availableStaffResponse = AvailableMedicalStaffResponse.fromJson(response.data);
//       return availableStaffResponse.availableStaff;
//     } catch (e) {
//       debugPrint('Error loading available medical staff: $e');
//       return [];
//     }
//   }

//   // Load staff types
//   Future<List<StaffType>> loadStaffTypes() async {
//     try {
//       final response = await _apiService.get('/medical-staff/types');
//       final typesResponse = StaffTypesResponse.fromJson(response.data);
//       return typesResponse.staffTypes;
//     } catch (e) {
//       debugPrint('Error loading staff types: $e');
//       return [];
//     }
//   }

//   // Load staff statistics
//   Future<ApiResult<StaffStats>> loadStaffStats() async {
//     try {
//       final response = await _apiService.get('/medical-staff/stats');
//       final stats = StaffStats.fromJson(response.data);
//       return ApiResult.success(stats);
//     } catch (e) {
//       return ApiResult.error('Error loading staff stats: ${e.toString()}');
//     }
//   }

//   // Create new medical staff
//   Future<ApiResult<MedicalStaff>> createMedicalStaff(Map<String, dynamic> data) async {
//     try {
//       debugPrint('🌐 Creating medical staff with data: $data');

//       final response = await _apiService.post('/medical-staff', data);
//       final medicalStaff = MedicalStaff.fromJson(response.data['medical_staff']);

//       // Refresh staff list
//       unawaited(loadMedicalStaff(
//         staffType: state.filters.staffType,
//         department: state.filters.department,
//         isAvailable: state.filters.isAvailable,
//         specialization: state.filters.specialization,
//       ));

//       return ApiResult.success(medicalStaff);
//     } on DioException catch (e) {
//       debugPrint('❌ Dio error creating medical staff: $e');
      
//       String errorMessage = 'Error creating medical staff';
//       if (e.response?.statusCode == 400) {
//         final errorData = e.response?.data;
//         if (errorData is Map<String, dynamic>) {
//           errorMessage = errorData['error'] ?? 
//                        errorData['message'] ?? 
//                        'Validation error';
//         }
//       }
      
//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       debugPrint('❌ Error creating medical staff: $e');
//       return ApiResult.error('Error creating medical staff: ${e.toString()}');
//     }
//   }

//   // Update medical staff
//   Future<ApiResult<MedicalStaff>> updateMedicalStaff(
//       String staffId, Map<String, dynamic> data) async {
//     try {
//       final response = await _apiService.put('/medical-staff/$staffId', data);
//       final medicalStaff = MedicalStaff.fromJson(response.data['medical_staff']);

//       // Refresh staff list
//       unawaited(loadMedicalStaff(
//         staffType: state.filters.staffType,
//         department: state.filters.department,
//         isAvailable: state.filters.isAvailable,
//         specialization: state.filters.specialization,
//       ));

//       return ApiResult.success(medicalStaff);
//     } on DioException catch (e) {
//       String errorMessage = 'Error updating medical staff';
//       if (e.response?.statusCode == 400) {
//         final errorData = e.response?.data;
//         if (errorData is Map<String, dynamic>) {
//           errorMessage = errorData['error'] ?? 
//                        errorData['message'] ?? 
//                        'Validation error';
//         }
//       }
//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       return ApiResult.error('Error updating medical staff: ${e.toString()}');
//     }
//   }

//   // Reset filters
//   void resetFilters() {
//     state = state.copyWith(
//       filters: const MedicalStaffFilters(),
//     );
//     loadMedicalStaff();
//   }

//   void _cancelPendingRequests() {
//     _currentRequestToken?.cancel();
//     _currentRequestToken = CancelToken();
//   }

//   bool _isRequestCancelled(dynamic error) {
//     return error is DioException && error.type == DioExceptionType.cancel;
//   }

//   @override
//   void dispose() {
//     _currentRequestToken?.cancel();
//     super.dispose();
//   }
// }

// // State classes
// class MedicalStaffState {
//   final List<MedicalStaff> medicalStaff;
//   final bool isLoading;
//   final String error;
//   final MedicalStaffFilters filters;

//   const MedicalStaffState({
//     required this.medicalStaff,
//     required this.isLoading,
//     required this.error,
//     required this.filters,
//   });

//   factory MedicalStaffState.initial() => const MedicalStaffState(
//         medicalStaff: [],
//         isLoading: false,
//         error: '',
//         filters: MedicalStaffFilters(),
//       );

//   MedicalStaffState copyWith({
//     List<MedicalStaff>? medicalStaff,
//     bool? isLoading,
//     String? error,
//     MedicalStaffFilters? filters,
//   }) {
//     return MedicalStaffState(
//       medicalStaff: medicalStaff ?? this.medicalStaff,
//       isLoading: isLoading ?? this.isLoading,
//       error: error ?? this.error,
//       filters: filters ?? this.filters,
//     );
//   }
// }

// class MedicalStaffFilters {
//   final String staffType;
//   final String department;
//   final bool? isAvailable;
//   final String specialization;

//   const MedicalStaffFilters({
//     this.staffType = '',
//     this.department = '',
//     this.isAvailable,
//     this.specialization = '',
//   });

//   MedicalStaffFilters copyWith({
//     String? staffType,
//     String? department,
//     bool? isAvailable,
//     String? specialization,
//   }) {
//     return MedicalStaffFilters(
//       staffType: staffType ?? this.staffType,
//       department: department ?? this.department,
//       isAvailable: isAvailable ?? this.isAvailable,
//       specialization: specialization ?? this.specialization,
//     );
//   }

//   bool get hasActiveFilters => 
//       staffType.isNotEmpty || 
//       department.isNotEmpty || 
//       isAvailable != null || 
//       specialization.isNotEmpty;
// }

// // Provider declarations
// final medicalStaffProvider =
//     StateNotifierProvider<MedicalStaffProvider, MedicalStaffState>((ref) {
//   return MedicalStaffProvider(ref);
// });

// final staffStatsProvider =
//     FutureProvider<StaffStats>((ref) async {
//   final result = await ref.read(medicalStaffProvider.notifier).loadStaffStats();
//   if (result.isSuccess) {
//     return result.data!;
//   } else {
//     throw Exception(result.error);
//   }
// });

// final availableMedicalStaffProvider = 
//     FutureProvider.family<List<MedicalStaff>, Map<String, dynamic>>((ref, params) async {
//   return ref.read(medicalStaffProvider.notifier).loadAvailableMedicalStaff(
//     staffType: params['staff_type']!,
//     date: params['date'],
//   );
// });

// final staffTypesProvider = FutureProvider<List<StaffType>>((ref) async {
//   return ref.read(medicalStaffProvider.notifier).loadStaffTypes();
// });

// class ApiResult<T> {
//   final T? data;
//   final String error;
//   final bool isSuccess;

//   ApiResult.success(this.data)
//       : error = '',
//         isSuccess = true;

//   ApiResult.error(this.error)
//       : data = null,
//         isSuccess = false;
// }