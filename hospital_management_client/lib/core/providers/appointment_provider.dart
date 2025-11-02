// import 'dart:async';
// import 'package:dio/dio.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:hospital_management_client/core/models/appointment_model.dart';
// import 'package:hospital_management_client/core/models/billing_model.dart';
// import 'package:hospital_management_client/core/services/api_service.dart';

// class AppointmentProvider extends StateNotifier<AppointmentState> {
//   final Ref ref;
//   final ApiService _apiService;

//   CancelToken? _currentRequestToken;

//   AppointmentProvider(this.ref)
//       : _apiService = ApiService(),
//         super(AppointmentState.initial());

//   // Load appointments with filters
//   Future<void> loadAppointments({
//     int page = 1,
//     String? status,
//     String? date,
//     String? medicalStaffId,
//   }) async {
//     try {
//       _cancelPendingRequests();

//       state = state.copyWith(isLoading: true, error: '');

//       final params = <String, dynamic>{
//         'page': page,
//         'limit': 20,
//       };

//       if (status != null && status.isNotEmpty) {
//         params['status'] = status;
//       }
//       if (date != null && date.isNotEmpty) {
//         params['date'] = date;
//       }
//       if (medicalStaffId != null && medicalStaffId.isNotEmpty) {
//         params['medical_staff_id'] = medicalStaffId;
//       }

//       final response = await _apiService.get('/appointments',
//           params: params, cancelToken: _currentRequestToken);

//       final responseData = response.data;
//       final appointmentsData = responseData['appointments'] as List? ?? [];
//       final paginationData = responseData['pagination'] as Map<String, dynamic>? ?? {};

//       final appointments = appointmentsData
//           .map<Appointment>((appointmentJson) => Appointment.fromJson(appointmentJson))
//           .toList();

//       final pagination = Pagination.fromJson(paginationData);

//       state = state.copyWith(
//         appointments: appointments,
//         pagination: pagination,
//         isLoading: false,
//         filters: state.filters.copyWith(
//           status: status ?? '',
//           date: date ?? '',
//           medicalStaffId: medicalStaffId ?? '',
//         ),
//       );
//     } catch (e) {
//       if (_isRequestCancelled(e)) return;
//       state = state.copyWith(
//         isLoading: false,
//         error: 'Error loading appointments: ${e.toString()}',
//       );
//     }
//   }

//   // Create appointment with automatic bill generation
//   Future<ApiResult<AppointmentCreationResult>> createAppointment(Map<String, dynamic> data) async {
//     try {
//       debugPrint('🌐 Creating appointment with automatic billing...');

//       // Validate required fields
//       if (data['patient_id'] == null ||
//           data['medical_staff_id'] == null ||
//           data['appointment_date'] == null) {
//         return ApiResult.error(
//             'Missing required fields: patient_id, medical_staff_id, and appointment_date are required');
//       }

//       // For nurse services, include service_type
//       final appointmentData = {
//         'patient_id': int.parse(data['patient_id'].toString()),
//         'medical_staff_id': int.parse(data['medical_staff_id'].toString()),
//         'appointment_date': data['appointment_date'],
//         'appointment_time': data['appointment_time'],
//         'type': data['type'] ?? 'consultation',
//         'service_type': data['service_type'],
//         'reason': data['reason'] ?? '',
//         'is_emergency': data['is_emergency'] ?? false,
//       };

//       debugPrint('📦 Sending appointment data: $appointmentData');

//       final response = await _apiService.post('/appointments', appointmentData);

//       debugPrint('✅ Appointment created successfully: ${response.data}');

//       final appointment = Appointment.fromJson(response.data['appointment']);
      
//       // Handle bill generation response
//       final billGenerated = response.data['bill_generated'] ?? false;
//       final billGenerationWarning = response.data['bill_generation_warning'] as String?;
//       final serviceFee = (response.data['service_fee'] as num?)?.toDouble() ?? 0.0;
//       final requiresBillingConfirmation = response.data['requires_billing_confirmation'] ?? true;

//       final result = AppointmentCreationResult(
//         appointment: appointment,
//         billGenerated: billGenerated,
//         billGenerationWarning: billGenerationWarning,
//         serviceFee: serviceFee,
//         requiresBillingConfirmation: requiresBillingConfirmation,
//       );

//       if (billGenerated) {
//         debugPrint('✅ Bill automatically generated for appointment');
//       } else if (billGenerationWarning != null) {
//         debugPrint('⚠️ Bill generation warning: $billGenerationWarning');
//       }

//       // Refresh appointments list
//       unawaited(loadAppointments());

//       return ApiResult.success(result);
//     } on DioException catch (e) {
//       debugPrint('❌ Dio error creating appointment: $e');
//       debugPrint('❌ Response data: ${e.response?.data}');
//       debugPrint('❌ Response status: ${e.response?.statusCode}');

//       String errorMessage = 'Error creating appointment';

//       if (e.response?.statusCode == 400) {
//         final errorData = e.response?.data;
//         if (errorData is Map<String, dynamic>) {
//           errorMessage = errorData['error'] ??
//               errorData['message'] ??
//               (errorData['details'] is List
//                   ? errorData['details'].join(', ')
//                   : 'Validation error');
//         }
//       } else if (e.response?.statusCode == 404) {
//         errorMessage = 'Patient or medical staff not found';
//       } else if (e.response?.statusCode == 403) {
//         errorMessage = 'Permission denied for this action';
//       } else if (e.response?.statusCode == 500) {
//         errorMessage = 'Server error. Please try again.';
//       }

//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       debugPrint('❌ Unexpected error creating appointment: $e');
//       return ApiResult.error('Unexpected error: ${e.toString()}');
//     }
//   }

//   // Update appointment details
//   Future<ApiResult<Appointment>> updateAppointment(
//       int appointmentId, Map<String, dynamic> data) async {
//     try {
//       debugPrint('🔄 Updating appointment ID: $appointmentId with data: $data');

//       // Validate required fields
//       if (data['patient_id'] == null ||
//           data['medical_staff_id'] == null ||
//           data['appointment_date'] == null) {
//         return ApiResult.error(
//             'Missing required fields: patient_id, medical_staff_id, and appointment_date are required');
//       }

//       // Prepare update data
//       final updateData = {
//         'patient_id': int.parse(data['patient_id'].toString()),
//         'medical_staff_id': int.parse(data['medical_staff_id'].toString()),
//         'appointment_date': data['appointment_date'],
//         'appointment_time': data['appointment_time'],
//         'type': data['type'] ?? 'consultation',
//         'service_type': data['service_type'],
//         'reason': data['reason'] ?? '',
//         'is_emergency': data['is_emergency'] ?? false,
//       };

//       debugPrint('📦 Sending update data: $updateData');

//       final response = await _apiService.put('/appointments/$appointmentId', updateData);

//       debugPrint('✅ Appointment updated successfully: ${response.data}');

//       final appointment = Appointment.fromJson(response.data['appointment']);

//       // Refresh appointments list
//       unawaited(loadAppointments());

//       return ApiResult.success(appointment);
//     } on DioException catch (e) {
//       debugPrint('❌ Dio error updating appointment: $e');
//       debugPrint('❌ Response data: ${e.response?.data}');
//       debugPrint('❌ Response status: ${e.response?.statusCode}');

//       String errorMessage = 'Error updating appointment';

//       if (e.response?.statusCode == 400) {
//         final errorData = e.response?.data;
//         if (errorData is Map<String, dynamic>) {
//           errorMessage = errorData['error'] ??
//               errorData['message'] ??
//               (errorData['details'] is List
//                   ? errorData['details'].join(', ')
//                   : 'Validation error');
//         }
//       } else if (e.response?.statusCode == 404) {
//         errorMessage = 'Appointment not found';
//       } else if (e.response?.statusCode == 403) {
//         errorMessage = 'Permission denied for this action';
//       } else if (e.response?.statusCode == 500) {
//         errorMessage = 'Server error. Please try again.';
//       }

//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       debugPrint('❌ Unexpected error updating appointment: $e');
//       return ApiResult.error('Unexpected error: ${e.toString()}');
//     }
//   }

//   // Update appointment status with new workflow
//   Future<ApiResult<Appointment>> updateAppointmentStatus(
//       String appointmentId, String status,
//       {String? notes}) async {
//     try {
//       final data = <String, dynamic>{
//         'status': status,
//         if (notes != null && notes.isNotEmpty) 'notes': notes,
//       };

//       final response = await _apiService.put('/appointments/$appointmentId/status', data);
//       final appointment = Appointment.fromJson(response.data['appointment']);

//       // Refresh appointments list
//       unawaited(loadAppointments());

//       return ApiResult.success(appointment);
//     } on DioException catch (e) {
//       String errorMessage = 'Error updating appointment status';
//       if (e.response?.statusCode == 403) {
//         errorMessage = 'Permission denied for this action';
//       } else if (e.response?.statusCode == 400) {
//         final errorData = e.response?.data;
//         if (errorData is Map<String, dynamic>) {
//           errorMessage = errorData['error'] ?? errorData['message'] ?? 'Validation error';
//         }
//       } else if (e.response?.statusCode == 404) {
//         errorMessage = 'Appointment not found';
//       }
//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       return ApiResult.error('Error updating appointment status: ${e.toString()}');
//     }
//   }

//   // Load appointment stats for new workflow
//   Future<ApiResult<AppointmentStats>> loadAppointmentStats() async {
//     try {
//       final response = await _apiService.get('/appointments/stats');
//       final stats = AppointmentStats.fromJson(response.data['stats']);
//       return ApiResult.success(stats);
//     } catch (e) {
//       return ApiResult.error('Error loading appointment stats: ${e.toString()}');
//     }
//   }

//   // Load patient history
//   Future<List<PatientHistory>> loadPatientHistory(String patientId,
//       {String? serviceType}) async {
//     try {
//       final params = <String, dynamic>{};
//       if (serviceType != null && serviceType.isNotEmpty) {
//         params['service_type'] = serviceType;
//       }

//       final response = await _apiService
//           .get('/appointments/patient-history/$patientId', params: params);

//       final historyData = response.data['history'] as List? ?? [];
//       return historyData
//           .map((historyJson) => PatientHistory.fromJson(historyJson))
//           .toList();
//     } catch (e) {
//       debugPrint('❌ Error loading patient history: $e');
//       return [];
//     }
//   }

//   // NEW: Get appointment with bill information
//   Future<ApiResult<AppointmentWithBill>> getAppointmentWithBill(String appointmentId) async {
//     try {
//       final response = await _apiService.get('/appointments/$appointmentId/with-bill');
//       final appointmentData = response.data['appointment'];
      
//       final appointment = Appointment.fromJson(appointmentData);
//       final bill = appointmentData['bill_id'] != null ? Bill.fromJson(appointmentData) : null;
      
//       final result = AppointmentWithBill(
//         appointment: appointment,
//         bill: bill,
//       );

//       return ApiResult.success(result);
//     } on DioException catch (e) {
//       debugPrint('❌ Dio error getting appointment with bill: $e');
//       debugPrint('❌ Response data: ${e.response?.data}');
      
//       String errorMessage = 'Error loading appointment details';
//       if (e.response?.statusCode == 404) {
//         errorMessage = 'Appointment not found';
//       }
      
//       return ApiResult.error(errorMessage);
//     } catch (e) {
//       debugPrint('❌ Unexpected error getting appointment with bill: $e');
//       return ApiResult.error('Error loading appointment details: ${e.toString()}');
//     }
//   }

//   // NEW: Get appointments with bill status
//   Future<ApiResult<List<AppointmentWithBill>>> getAppointmentsWithBills({
//     int page = 1,
//     String? status,
//     String? date,
//   }) async {
//     try {
//       final params = <String, dynamic>{
//         'page': page,
//         'limit': 20,
//       };

//       if (status != null && status.isNotEmpty) {
//         params['status'] = status;
//       }
//       if (date != null && date.isNotEmpty) {
//         params['date'] = date;
//       }

//       final response = await _apiService.get('/appointments', params: params);
//       final appointmentsData = response.data['appointments'] as List? ?? [];

//       final appointmentsWithBills = appointmentsData.map<AppointmentWithBill>((appointmentJson) {
//         final appointment = Appointment.fromJson(appointmentJson);
//         final bill = appointmentJson['bill_id'] != null ? Bill.fromJson(appointmentJson) : null;
        
//         return AppointmentWithBill(
//           appointment: appointment,
//           bill: bill,
//         );
//       }).toList();

//       return ApiResult.success(appointmentsWithBills);
//     } catch (e) {
//       debugPrint('❌ Error loading appointments with bills: $e');
//       return ApiResult.error('Error loading appointments: ${e.toString()}');
//     }
//   }

//   // Reset filters
//   void resetFilters() {
//     state = state.copyWith(
//       filters: const AppointmentFilters(),
//     );
//     loadAppointments();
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

// // NEW: Result class for appointment creation with bill information
// class AppointmentCreationResult {
//   final Appointment appointment;
//   final bool billGenerated;
//   final String? billGenerationWarning;
//   final double serviceFee;
//   final bool requiresBillingConfirmation;

//   const AppointmentCreationResult({
//     required this.appointment,
//     required this.billGenerated,
//     this.billGenerationWarning,
//     required this.serviceFee,
//     required this.requiresBillingConfirmation,
//   });

//   bool get hasBillGenerationWarning => billGenerationWarning != null;
// }

// // NEW: Combined class for appointment with bill information
// class AppointmentWithBill {
//   final Appointment appointment;
//   final Bill? bill;

//   const AppointmentWithBill({
//     required this.appointment,
//     this.bill,
//   });

//   bool get hasBill => bill != null;
//   bool get isBillPaid => bill?.isPaid ?? false;
//   bool get isBillPending => bill?.isPending ?? false;
// }

// // State classes
// class AppointmentState {
//   final List<Appointment> appointments;
//   final Pagination? pagination;
//   final bool isLoading;
//   final String error;
//   final AppointmentFilters filters;

//   const AppointmentState({
//     required this.appointments,
//     this.pagination,
//     required this.isLoading,
//     required this.error,
//     required this.filters,
//   });

//   factory AppointmentState.initial() => const AppointmentState(
//         appointments: [],
//         isLoading: false,
//         error: '',
//         filters: AppointmentFilters(),
//       );

//   AppointmentState copyWith({
//     List<Appointment>? appointments,
//     Pagination? pagination,
//     bool? isLoading,
//     String? error,
//     AppointmentFilters? filters,
//   }) {
//     return AppointmentState(
//       appointments: appointments ?? this.appointments,
//       pagination: pagination ?? this.pagination,
//       isLoading: isLoading ?? this.isLoading,
//       error: error ?? this.error,
//       filters: filters ?? this.filters,
//     );
//   }

//   int get currentPage => pagination?.page ?? 1;
// }

// class AppointmentFilters {
//   final String status;
//   final String date;
//   final String medicalStaffId;

//   const AppointmentFilters({
//     this.status = '',
//     this.date = '',
//     this.medicalStaffId = '',
//   });

//   AppointmentFilters copyWith({
//     String? status,
//     String? date,
//     String? medicalStaffId,
//   }) {
//     return AppointmentFilters(
//       status: status ?? this.status,
//       date: date ?? this.date,
//       medicalStaffId: medicalStaffId ?? this.medicalStaffId,
//     );
//   }

//   bool get hasActiveFilters =>
//       status.isNotEmpty || date.isNotEmpty || medicalStaffId.isNotEmpty;
// }

// // Provider declarations
// final appointmentProvider =
//     StateNotifierProvider<AppointmentProvider, AppointmentState>((ref) {
//   return AppointmentProvider(ref);
// });

// final appointmentStatsProvider = FutureProvider<AppointmentStats>((ref) async {
//   final result = await ref.read(appointmentProvider.notifier).loadAppointmentStats();
//   if (result.isSuccess) {
//     return result.data!;
//   } else {
//     throw Exception(result.error);
//   }
// });

// final patientHistoryProvider =
//     FutureProvider.family<List<PatientHistory>, Map<String, dynamic>>((ref, filters) {
//   return ref.read(appointmentProvider.notifier).loadPatientHistory(
//         filters['patient_id'],
//         serviceType: filters['service_type'],
//       );
// });

// // NEW: Provider for appointment with bill
// final appointmentWithBillProvider = FutureProvider.family<AppointmentWithBill, String>((ref, appointmentId) async {
//   final result = await ref.read(appointmentProvider.notifier).getAppointmentWithBill(appointmentId);
//   if (result.isSuccess) {
//     return result.data!;
//   } else {
//     throw Exception(result.error);
//   }
// });

// // NEW: Provider for appointments with bills
// final appointmentsWithBillsProvider = FutureProvider.family<List<AppointmentWithBill>, Map<String, dynamic>>((ref, filters) async {
//   final result = await ref.read(appointmentProvider.notifier).getAppointmentsWithBills(
//     page: filters['page'] ?? 1,
//     status: filters['status'],
//     date: filters['date'],
//   );
//   if (result.isSuccess) {
//     return result.data!;
//   } else {
//     throw Exception(result.error);
//   }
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

// appointment_provider.dart - SEPARATED FROM BILLING
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class AppointmentProvider extends StateNotifier<AppointmentState> {
  final Ref ref;
  final ApiService _apiService;

  CancelToken? _currentRequestToken;

  AppointmentProvider(this.ref)
      : _apiService = ApiService(),
        super(AppointmentState.initial());

  // Load appointments with filters
  Future<void> loadAppointments({
    int page = 1,
    String? status,
    String? date,
    String? medicalStaffId,
    bool? hasBill,
  }) async {
    try {
      _cancelPendingRequests();

      state = state.copyWith(isLoading: true, error: '');

      final params = <String, dynamic>{
        'page': page,
        'limit': 20,
      };

      if (status != null && status.isNotEmpty) {
        params['status'] = status;
      }
      if (date != null && date.isNotEmpty) {
        params['date'] = date;
      }
      if (medicalStaffId != null && medicalStaffId.isNotEmpty) {
        params['medical_staff_id'] = medicalStaffId;
      }
      if (hasBill != null) {
        params['has_bill'] = hasBill.toString();
      }

      final response = await _apiService.get('/appointments',
          params: params, cancelToken: _currentRequestToken);

      final responseData = response.data;
      final appointmentsData = responseData['appointments'] as List? ?? [];
      final paginationData = responseData['pagination'] as Map<String, dynamic>? ?? {};

      final appointments = appointmentsData
          .map<Appointment>((appointmentJson) => Appointment.fromJson(appointmentJson))
          .toList();

      final pagination = Pagination.fromJson(paginationData);

      state = state.copyWith(
        appointments: appointments,
        pagination: pagination,
        isLoading: false,
        filters: state.filters.copyWith(
          status: status ?? '',
          date: date ?? '',
          medicalStaffId: medicalStaffId ?? '',
          hasBill: hasBill,
        ),
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading appointments: ${e.toString()}',
      );
    }
  }

  // Create appointment - NO AUTOMATIC BILLING
  Future<ApiResult<Appointment>> createAppointment(Map<String, dynamic> data) async {
    try {
      debugPrint('🌐 Creating appointment...');

      // Validate required fields
      if (data['patient_id'] == null ||
          data['medical_staff_id'] == null ||
          data['appointment_date'] == null) {
        return ApiResult.error(
            'Missing required fields: patient_id, medical_staff_id, and appointment_date are required');
      }

      final appointmentData = {
        'patient_id': int.parse(data['patient_id'].toString()),
        'medical_staff_id': int.parse(data['medical_staff_id'].toString()),
        'appointment_date': data['appointment_date'],
        'appointment_time': data['appointment_time'],
        'type': data['type'] ?? 'consultation',
        'service_type': data['service_type'],
        'reason': data['reason'] ?? '',
        'is_emergency': data['is_emergency'] ?? false,
      };

      debugPrint('📦 Sending appointment data: $appointmentData');

      final response = await _apiService.post('/appointments', appointmentData);

      debugPrint('✅ Appointment created successfully: ${response.data}');

      final appointment = Appointment.fromJson(response.data['appointment']);

      // Refresh appointments list
      unawaited(loadAppointments());

      return ApiResult.success(appointment);
    } on DioException catch (e) {
      debugPrint('❌ Dio error creating appointment: $e');
      debugPrint('❌ Response data: ${e.response?.data}');
      debugPrint('❌ Response status: ${e.response?.statusCode}');

      String errorMessage = 'Error creating appointment';

      if (e.response?.statusCode == 400) {
        final errorData = e.response?.data;
        if (errorData is Map<String, dynamic>) {
          errorMessage = errorData['error'] ??
              errorData['message'] ??
              (errorData['details'] is List
                  ? errorData['details'].join(', ')
                  : 'Validation error');
        }
      } else if (e.response?.statusCode == 404) {
        errorMessage = 'Patient or medical staff not found';
      } else if (e.response?.statusCode == 403) {
        errorMessage = 'Permission denied for this action';
      } else if (e.response?.statusCode == 500) {
        errorMessage = 'Server error. Please try again.';
      }

      return ApiResult.error(errorMessage);
    } catch (e) {
      debugPrint('❌ Unexpected error creating appointment: $e');
      return ApiResult.error('Unexpected error: ${e.toString()}');
    }
  }

  // Update appointment details
  Future<ApiResult<Appointment>> updateAppointment(
      int appointmentId, Map<String, dynamic> data) async {
    try {
      debugPrint('🔄 Updating appointment ID: $appointmentId with data: $data');

      // Validate required fields
      if (data['patient_id'] == null ||
          data['medical_staff_id'] == null ||
          data['appointment_date'] == null) {
        return ApiResult.error(
            'Missing required fields: patient_id, medical_staff_id, and appointment_date are required');
      }

      // Prepare update data
      final updateData = {
        'patient_id': int.parse(data['patient_id'].toString()),
        'medical_staff_id': int.parse(data['medical_staff_id'].toString()),
        'appointment_date': data['appointment_date'],
        'appointment_time': data['appointment_time'],
        'type': data['type'] ?? 'consultation',
        'service_type': data['service_type'],
        'reason': data['reason'] ?? '',
        'is_emergency': data['is_emergency'] ?? false,
      };

      debugPrint('📦 Sending update data: $updateData');

      final response = await _apiService.put('/appointments/$appointmentId', updateData);

      debugPrint('✅ Appointment updated successfully: ${response.data}');

      final appointment = Appointment.fromJson(response.data['appointment']);

      // Refresh appointments list
      unawaited(loadAppointments());

      return ApiResult.success(appointment);
    } on DioException catch (e) {
      debugPrint('❌ Dio error updating appointment: $e');
      debugPrint('❌ Response data: ${e.response?.data}');
      debugPrint('❌ Response status: ${e.response?.statusCode}');

      String errorMessage = 'Error updating appointment';

      if (e.response?.statusCode == 400) {
        final errorData = e.response?.data;
        if (errorData is Map<String, dynamic>) {
          errorMessage = errorData['error'] ??
              errorData['message'] ??
              (errorData['details'] is List
                  ? errorData['details'].join(', ')
                  : 'Validation error');
        }
      } else if (e.response?.statusCode == 404) {
        errorMessage = 'Appointment not found';
      } else if (e.response?.statusCode == 403) {
        errorMessage = 'Permission denied for this action';
      } else if (e.response?.statusCode == 500) {
        errorMessage = 'Server error. Please try again.';
      }

      return ApiResult.error(errorMessage);
    } catch (e) {
      debugPrint('❌ Unexpected error updating appointment: $e');
      return ApiResult.error('Unexpected error: ${e.toString()}');
    }
  }

  // Update appointment status
  Future<ApiResult<Appointment>> updateAppointmentStatus(
      String appointmentId, String status,
      {String? notes}) async {
    try {
      final data = <String, dynamic>{
        'status': status,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      };

      final response = await _apiService.put('/appointments/$appointmentId/status', data);
      final appointment = Appointment.fromJson(response.data['appointment']);

      // Refresh appointments list
      unawaited(loadAppointments());

      return ApiResult.success(appointment);
    } on DioException catch (e) {
      String errorMessage = 'Error updating appointment status';
      if (e.response?.statusCode == 403) {
        errorMessage = 'Permission denied for this action';
      } else if (e.response?.statusCode == 400) {
        final errorData = e.response?.data;
        if (errorData is Map<String, dynamic>) {
          errorMessage = errorData['error'] ?? errorData['message'] ?? 'Validation error';
        }
      } else if (e.response?.statusCode == 404) {
        errorMessage = 'Appointment not found';
      }
      return ApiResult.error(errorMessage);
    } catch (e) {
      return ApiResult.error('Error updating appointment status: ${e.toString()}');
    }
  }

  // Load appointment stats
  Future<ApiResult<AppointmentStats>> loadAppointmentStats() async {
    try {
      final response = await _apiService.get('/appointments/stats');
      final stats = AppointmentStats.fromJson(response.data['stats']);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading appointment stats: ${e.toString()}');
    }
  }

  // Load patient history
  Future<List<PatientHistory>> loadPatientHistory(String patientId,
      {String? serviceType}) async {
    try {
      final params = <String, dynamic>{};
      if (serviceType != null && serviceType.isNotEmpty) {
        params['service_type'] = serviceType;
      }

      final response = await _apiService
          .get('/appointments/patient-history/$patientId', params: params);

      final historyData = response.data['history'] as List? ?? [];
      return historyData
          .map((historyJson) => PatientHistory.fromJson(historyJson))
          .toList();
    } catch (e) {
      debugPrint('❌ Error loading patient history: $e');
      return [];
    }
  }

  // Load appointments without bills
  Future<ApiResult<List<Appointment>>> loadAppointmentsWithoutBills({
    int page = 1,
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': 20,
      };

      if (dateFrom != null) params['date_from'] = dateFrom;
      if (dateTo != null) params['date_to'] = dateTo;

      final response = await _apiService.get('/appointments/without-bills', params: params);
      final appointmentsData = response.data['appointments'] as List? ?? [];

      final appointments = appointmentsData
          .map<Appointment>((appointmentJson) => Appointment.fromJson(appointmentJson))
          .toList();

      return ApiResult.success(appointments);
    } catch (e) {
      return ApiResult.error('Error loading appointments without bills: ${e.toString()}');
    }
  }

  // Reset filters
  void resetFilters() {
    state = state.copyWith(
      filters: const AppointmentFilters(),
    );
    loadAppointments();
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

// State classes
class AppointmentState {
  final List<Appointment> appointments;
  final Pagination? pagination;
  final bool isLoading;
  final String error;
  final AppointmentFilters filters;

  const AppointmentState({
    required this.appointments,
    this.pagination,
    required this.isLoading,
    required this.error,
    required this.filters,
  });

  factory AppointmentState.initial() => const AppointmentState(
        appointments: [],
        isLoading: false,
        error: '',
        filters: AppointmentFilters(),
      );

  AppointmentState copyWith({
    List<Appointment>? appointments,
    Pagination? pagination,
    bool? isLoading,
    String? error,
    AppointmentFilters? filters,
  }) {
    return AppointmentState(
      appointments: appointments ?? this.appointments,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      filters: filters ?? this.filters,
    );
  }

  int get currentPage => pagination?.page ?? 1;
}

class AppointmentFilters {
  final String status;
  final String date;
  final String medicalStaffId;
  final bool? hasBill;

  const AppointmentFilters({
    this.status = '',
    this.date = '',
    this.medicalStaffId = '',
    this.hasBill,
  });

  AppointmentFilters copyWith({
    String? status,
    String? date,
    String? medicalStaffId,
    bool? hasBill,
  }) {
    return AppointmentFilters(
      status: status ?? this.status,
      date: date ?? this.date,
      medicalStaffId: medicalStaffId ?? this.medicalStaffId,
      hasBill: hasBill ?? this.hasBill,
    );
  }

  bool get hasActiveFilters =>
      status.isNotEmpty || date.isNotEmpty || medicalStaffId.isNotEmpty || hasBill != null;
}

// Provider declarations
final appointmentProvider =
    StateNotifierProvider<AppointmentProvider, AppointmentState>((ref) {
  return AppointmentProvider(ref);
});

final appointmentStatsProvider = FutureProvider<AppointmentStats>((ref) async {
  final result = await ref.read(appointmentProvider.notifier).loadAppointmentStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final patientHistoryProvider =
    FutureProvider.family<List<PatientHistory>, Map<String, dynamic>>((ref, filters) {
  return ref.read(appointmentProvider.notifier).loadPatientHistory(
        filters['patient_id'],
        serviceType: filters['service_type'],
      );
});

final appointmentsWithoutBillsProvider = FutureProvider.family<List<Appointment>, Map<String, dynamic>>((ref, filters) async {
  final result = await ref.read(appointmentProvider.notifier).loadAppointmentsWithoutBills(
    page: filters['page'] ?? 1,
    dateFrom: filters['date_from'],
    dateTo: filters['date_to'],
  );
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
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