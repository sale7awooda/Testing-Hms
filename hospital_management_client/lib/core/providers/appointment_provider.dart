// lib/core/providers/appointment_provider.dart - FIXED VERSION
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
// import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class AppointmentProvider extends StateNotifier<AppointmentState> {
  final Ref ref;
  final ApiService _apiService;

  CancelToken? _currentRequestToken;

  AppointmentProvider(this.ref)
      : _apiService = ApiService(),
        super(AppointmentState.initial());

  // Load appointments with enhanced filters
  Future<void> loadAppointments({
    int page = 1,
    String? status,
    String? date,
    int? doctorId,
    String? paymentStatus,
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
      if (doctorId != null) {
        params['doctor_id'] = doctorId;
      }
      if (paymentStatus != null && paymentStatus.isNotEmpty) {
        params['payment_status'] = paymentStatus;
      }

      final response = await _apiService.get('/appointments',
          params: params,
          cancelToken: _currentRequestToken);

      // Handle the response data directly instead of using AppointmentsResponse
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
          doctorId: doctorId,
          paymentStatus: paymentStatus ?? '',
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

  // Load available medical staff by type
  Future<List<MedicalStaff>> loadAvailableMedicalStaff({
    required String staffType,
    String? date,
    String? department,
    String? specialization,
  }) async {
    try {
      final params = <String, dynamic>{
        'type': staffType,
      };

      if (date != null && date.isNotEmpty) {
        params['date'] = date;
      }
      if (department != null && department.isNotEmpty) {
        params['department'] = department;
      }
      if (specialization != null && specialization.isNotEmpty) {
        params['specialization'] = specialization;
      }

      final response = await _apiService.get('/medical-professionals', params: params);
      
      final staffData = response.data['medical_staff'] as List? ?? [];
      return staffData.map((staffJson) => MedicalStaff.fromJson(staffJson)).toList();
    } catch (e) {
      debugPrint('❌ Error loading medical staff: $e');
      return [];
    }
  }

  // Load available doctors (convenience method)
  Future<List<MedicalStaff>> loadAvailableDoctors({String? date, String? specialization}) async {
    return loadAvailableMedicalStaff(
      staffType: 'doctor',
      date: date,
      specialization: specialization,
    );
  }

  // Load available nurses
  Future<List<MedicalStaff>> loadAvailableNurses({String? date, String? department, String? shift}) async {
    return loadAvailableMedicalStaff(
      staffType: 'nurse',
      date: date,
      department: department,
    );
  }

  // Create appointment with new workflow
  Future<ApiResult<Appointment>> createAppointment(Map<String, dynamic> data) async {
    try {
      debugPrint('🌐 Creating appointment with new workflow: $data');

      // Validate required fields
      if (data['patient_id'] == null || data['doctor_id'] == null || data['appointment_date'] == null) {
        return ApiResult.error('Missing required fields: patient_id, doctor_id, and appointment_date are required');
      }

      final appointmentData = {
        'patient_id': int.parse(data['patient_id'].toString()),
        'doctor_id': int.parse(data['doctor_id'].toString()),
        'appointment_date': data['appointment_date'],
        'appointment_time': data['appointment_time'],
        'type': data['type'] ?? 'consultation',
        'reason': data['reason'] ?? '',
        'is_emergency': data['is_emergency'] ?? false,
      };

      debugPrint('📦 Sending appointment data: $appointmentData');

      final response = await _apiService.post('/appointments', appointmentData);

      debugPrint('✅ Appointment created successfully: ${response.data}');

      final appointment = Appointment.fromJson(response.data['appointment']);

      // Show appropriate message based on payment requirement
      if (response.data['requires_payment'] == true) {
        debugPrint('💰 Appointment requires payment: ${response.data['consultation_fee']}');
      }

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
                       (errorData['details'] is List ? errorData['details'].join(', ') : 'Validation error');
        }
      } else if (e.response?.statusCode == 404) {
        errorMessage = 'Patient or medical professional not found';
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

  // Update appointment status with permission checks
  Future<ApiResult<Appointment>> updateAppointmentStatus(
      String appointmentId, String status, {String? refundReason}) async {
    try {
      final data = <String, dynamic>{'status': status};
      if (refundReason != null && refundReason.isNotEmpty) {
        data['refund_reason'] = refundReason;
      }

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

  // Update appointment
  Future<ApiResult<Appointment>> updateAppointment(
      String appointmentId, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.put('/appointments/$appointmentId', data);
      final appointment = Appointment.fromJson(response.data['appointment']);

      // Refresh appointments list
      unawaited(loadAppointments());

      return ApiResult.success(appointment);
    } on DioException catch (e) {
      String errorMessage = 'Error updating appointment';
      if (e.response?.statusCode == 400) {
        final errorData = e.response?.data;
        if (errorData is Map<String, dynamic>) {
          errorMessage = errorData['error'] ?? 
                       errorData['message'] ?? 
                       'Validation error';
        }
      } else if (e.response?.statusCode == 403) {
        errorMessage = 'Permission denied for this action';
      }
      return ApiResult.error(errorMessage);
    } catch (e) {
      return ApiResult.error('Error updating appointment: ${e.toString()}');
    }
  }

  // Load appointment stats
  Future<ApiResult<AppointmentStats>> loadAppointmentStats() async {
    try {
      final response = await _apiService.get('/appointments/stats');
      final stats = AppointmentStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading appointment stats: ${e.toString()}');
    }
  }

  // Load patient history
  Future<List<PatientHistory>> loadPatientHistory(String patientId, {String? serviceType}) async {
    try {
      final params = <String, dynamic>{};
      if (serviceType != null && serviceType.isNotEmpty) {
        params['service_type'] = serviceType;
      }

      final response = await _apiService.get('/appointments/patient-history/$patientId', params: params);
      
      final historyData = response.data['history'] as List? ?? [];
      return historyData.map((historyJson) => PatientHistory.fromJson(historyJson)).toList();
    } catch (e) {
      debugPrint('❌ Error loading patient history: $e');
      return [];
    }
  }

  // Load available dates for a medical staff member
  Future<List<AvailableDate>> loadAvailableDates(String staffId) async {
    try {
      final response = await _apiService.get(
        '/appointments/available-dates',
        params: {'doctor_id': staffId},
      );
      
      final datesData = response.data['available_dates'] as List? ?? [];
      return datesData.map((dateJson) => AvailableDate.fromJson(dateJson)).toList();
    } catch (e) {
      debugPrint('❌ Error loading available dates: $e');
      return [];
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

// Enhanced state classes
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
  final int? doctorId;
  final String paymentStatus;

  const AppointmentFilters({
    this.status = '',
    this.date = '',
    this.doctorId,
    this.paymentStatus = '',
  });

  AppointmentFilters copyWith({
    String? status,
    String? date,
    int? doctorId,
    String? paymentStatus,
  }) {
    return AppointmentFilters(
      status: status ?? this.status,
      date: date ?? this.date,
      doctorId: doctorId ?? this.doctorId,
      paymentStatus: paymentStatus ?? this.paymentStatus,
    );
  }

  bool get hasActiveFilters => 
      status.isNotEmpty || date.isNotEmpty || doctorId != null || paymentStatus.isNotEmpty;
}

// Available date model
class AvailableDate {
  final String date;
  final String day;
  final int appointmentCount;
  final int maxAppointments;
  final int availableSlots;
  final int availabilityScore;

  const AvailableDate({
    required this.date,
    required this.day,
    required this.appointmentCount,
    required this.maxAppointments,
    required this.availableSlots,
    required this.availabilityScore,
  });

  factory AvailableDate.fromJson(Map<String, dynamic> json) {
    return AvailableDate(
      date: json['date'] ?? '',
      day: json['day'] ?? '',
      appointmentCount: json['appointment_count'] ?? 0,
      maxAppointments: json['max_appointments'] ?? 8,
      availableSlots: json['available_slots'] ?? 0,
      availabilityScore: json['availability_score'] ?? 0,
    );
  }
}

// Fixed AppointmentsResponse class
@immutable
class AppointmentsResponse {
  final List<Appointment> appointments;
  final Pagination pagination;

  const AppointmentsResponse({
    required this.appointments,
    required this.pagination,
  });

  factory AppointmentsResponse.fromJson(Map<String, dynamic> json) {
    final appointmentsData = json['appointments'] as List? ?? [];
    final paginationData = json['pagination'] as Map<String, dynamic>? ?? {};

    return AppointmentsResponse(
      appointments: appointmentsData
          .map<Appointment>((appointmentJson) => Appointment.fromJson(appointmentJson))
          .toList(),
      pagination: Pagination.fromJson(paginationData),
    );
  }
}

// Fixed Appointment model
// @immutable
// class Appointment {
//   final String id;
//   final String patientId;
//   final String patientName;
//   final String patientRecordId;
//   final String doctorId;
//   final String doctorName;
//   final String specialization;
//   final String staffType;
//   final DateTime appointmentDate;
//   final String? appointmentTime;
//   final String type;
//   final String reason;
//   final bool isEmergency;
//   final String status;
//   final String notes;
//   final DateTime createdAt;
//   final DateTime? updatedAt;
//   final String? paymentStatus;
//   final double? finalAmount;
//   final String? billingId;

//   const Appointment({
//     required this.id,
//     required this.patientId,
//     required this.patientName,
//     required this.patientRecordId,
//     required this.doctorId,
//     required this.doctorName,
//     required this.specialization,
//     required this.staffType,
//     required this.appointmentDate,
//     this.appointmentTime,
//     required this.type,
//     required this.reason,
//     required this.isEmergency,
//     required this.status,
//     required this.notes,
//     required this.createdAt,
//     this.updatedAt,
//     this.paymentStatus,
//     this.finalAmount,
//     this.billingId,
//   });

//   factory Appointment.fromJson(Map<String, dynamic> json) {
//     return Appointment(
//       id: json['id'].toString(),
//       patientId: json['patient_id'].toString(),
//       patientName: json['patient_name'] ?? '',
//       patientRecordId: json['patient_record_id'] ?? '',
//       doctorId: json['doctor_id'].toString(),
//       doctorName: json['doctor_name'] ?? '',
//       specialization: json['specialization'] ?? '',
//       staffType: json['staff_type'] ?? 'doctor',
//       appointmentDate: DateTime.parse(json['appointment_date']),
//       appointmentTime: json['appointment_time'],
//       type: json['type'] ?? 'consultation',
//       reason: json['reason'] ?? '',
//       isEmergency: json['is_emergency'] == 1 || json['is_emergency'] == true,
//       status: json['status'] ?? 'pending_payment',
//       notes: json['notes'] ?? '',
//       createdAt: DateTime.parse(json['created_at']),
//       updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
//       paymentStatus: json['payment_status'],
//       finalAmount: json['final_amount'] != null ? (json['final_amount'] as num).toDouble() : null,
//       billingId: json['billing_id']?.toString(),
//     );
//   }

//   // Helper methods for status checks
//   bool get isPendingPayment => status == 'pending_payment';
//   bool get isConfirmed => status == 'confirmed';
//   bool get isScheduled => status == 'scheduled';
//   bool get isCompleted => status == 'completed';
//   bool get isCancelled => status == 'cancelled';
//   bool get requiresPayment => paymentStatus == 'pending' && finalAmount != null && finalAmount! > 0;

//   // Get status color
//   Color get statusColor {
//     switch (status) {
//       case 'pending_payment':
//         return Colors.orange;
//       case 'confirmed':
//         return Colors.blue;
//       case 'scheduled':
//         return Colors.green;
//       case 'completed':
//         return Colors.purple;
//       case 'cancelled':
//         return Colors.red;
//       case 'refunded':
//         return Colors.grey;
//       default:
//         return Colors.grey;
//     }
//   }

//   // For backward compatibility
//   String get appointmentType => type;
// }

// Fixed Pagination model
@immutable
class Pagination {
  final int page;
  final int limit;
  final int total;
  final int pages;

  const Pagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 10,
      total: json['total'] ?? 0,
      pages: json['pages'] ?? 1,
    );
  }
}

// Fixed AppointmentStats model
@immutable
class AppointmentStats {
  final int pendingPayment;
  final int confirmed;
  final int scheduled;
  final int completed;
  final int today;
  final int cancelled;
  final double revenue;
  final int total;

  const AppointmentStats({
    required this.pendingPayment,
    required this.confirmed,
    required this.scheduled,
    required this.completed,
    required this.today,
    required this.cancelled,
    required this.revenue,
    required this.total,
  });

  factory AppointmentStats.fromJson(Map<String, dynamic> json) {
    return AppointmentStats(
      pendingPayment: json['pending_payment'] ?? 0,
      confirmed: json['confirmed'] ?? 0,
      scheduled: json['scheduled'] ?? 0,
      completed: json['completed'] ?? 0,
      today: json['today'] ?? 0,
      cancelled: json['cancelled'] ?? 0,
      revenue: (json['revenue'] ?? 0).toDouble(),
      total: json['total'] ?? 0,
    );
  }
}

// Fixed PatientHistory model
@immutable
class PatientHistory {
  final String id;
  final String patientId;
  final String serviceType;
  final String serviceId;
  final DateTime serviceDate;
  final String description;
  final String? providerName;
  final String? providerType;
  final String status;
  final String? notes;
  final DateTime createdAt;

  const PatientHistory({
    required this.id,
    required this.patientId,
    required this.serviceType,
    required this.serviceId,
    required this.serviceDate,
    required this.description,
    this.providerName,
    this.providerType,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  factory PatientHistory.fromJson(Map<String, dynamic> json) {
    return PatientHistory(
      id: json['id'].toString(),
      patientId: json['patient_id'].toString(),
      serviceType: json['service_type'] ?? '',
      serviceId: json['service_id'].toString(),
      serviceDate: DateTime.parse(json['service_date']),
      description: json['description'] ?? '',
      providerName: json['provider_name'],
      providerType: json['provider_type'],
      status: json['status'] ?? '',
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

// Provider declarations
final appointmentProvider =
    StateNotifierProvider<AppointmentProvider, AppointmentState>((ref) {
  return AppointmentProvider(ref);
});

final appointmentStatsProvider =
    FutureProvider<AppointmentStats>((ref) async {
  final result = await ref.read(appointmentProvider.notifier).loadAppointmentStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final availableDoctorsProvider = FutureProvider.family<List<MedicalStaff>, String?>((ref, date) async {
  return ref.read(appointmentProvider.notifier).loadAvailableDoctors(date: date);
});

final availableNursesProvider = FutureProvider.family<List<MedicalStaff>, String?>((ref, date) async {
  return ref.read(appointmentProvider.notifier).loadAvailableNurses(date: date);
});

final medicalStaffProvider = FutureProvider.family<List<MedicalStaff>, Map<String, dynamic>>((ref, filters) async {
  return ref.read(appointmentProvider.notifier).loadAvailableMedicalStaff(
    staffType: filters['staff_type'] ?? 'doctor',
    date: filters['date'],
    department: filters['department'],
    specialization: filters['specialization'],
  );
});

final patientHistoryProvider = FutureProvider.family<List<PatientHistory>, Map<String, dynamic>>((ref, filters) {
  return ref.read(appointmentProvider.notifier).loadPatientHistory(
    filters['patient_id'],
    serviceType: filters['service_type'],
  );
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