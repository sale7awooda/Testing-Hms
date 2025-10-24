// // lib/core/models/appointment_model.dart
// import 'package:flutter/foundation.dart';

// @immutable
// class Appointment {
//   final String id;
//   final String patientId;
//   final String patientName;
//   final String patientRecordId;
//   final String doctorId;
//   final String doctorName;
//   final String specialization;
//   final DateTime appointmentDate;
//   final String type;
//   final String reason;
//   final bool isEmergency;
//   final String status;
//   final String notes;
//   final DateTime createdAt;
//   final DateTime? updatedAt;

//   const Appointment({
//     required this.id,
//     required this.patientId,
//     required this.patientName,
//     required this.patientRecordId,
//     required this.doctorId,
//     required this.doctorName,
//     required this.specialization,
//     required this.appointmentDate,
//     required this.type,
//     required this.reason,
//     required this.isEmergency,
//     required this.status,
//     required this.notes,
//     required this.createdAt,
//     this.updatedAt,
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
//       appointmentDate: DateTime.parse(json['appointment_date']),
//       type: json['type'] ?? 'consultation',
//       reason: json['reason'] ?? '',
//       isEmergency: json['is_emergency'] == 1 || json['is_emergency'] == true,
//       status: json['status'] ?? 'scheduled',
//       notes: json['notes'] ?? '',
//       createdAt: DateTime.parse(json['created_at']),
//       updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'patient_id': patientId,
//       'patient_name': patientName,
//       'patient_record_id': patientRecordId,
//       'doctor_id': doctorId,
//       'doctor_name': doctorName,
//       'specialization': specialization,
//       'appointment_date': appointmentDate.toIso8601String(),
//       'type': type,
//       'reason': reason,
//       'is_emergency': isEmergency,
//       'status': status,
//       'notes': notes,
//       'created_at': createdAt.toIso8601String(),
//       'updated_at': updatedAt?.toIso8601String(),
//     };
//   }

//   Appointment copyWith({
//     String? id,
//     String? patientId,
//     String? patientName,
//     String? patientRecordId,
//     String? doctorId,
//     String? doctorName,
//     String? specialization,
//     DateTime? appointmentDate,
//     String? type,
//     String? reason,
//     bool? isEmergency,
//     String? status,
//     String? notes,
//     DateTime? createdAt,
//     DateTime? updatedAt,
//   }) {
//     return Appointment(
//       id: id ?? this.id,
//       patientId: patientId ?? this.patientId,
//       patientName: patientName ?? this.patientName,
//       patientRecordId: patientRecordId ?? this.patientRecordId,
//       doctorId: doctorId ?? this.doctorId,
//       doctorName: doctorName ?? this.doctorName,
//       specialization: specialization ?? this.specialization,
//       appointmentDate: appointmentDate ?? this.appointmentDate,
//       type: type ?? this.type,
//       reason: reason ?? this.reason,
//       isEmergency: isEmergency ?? this.isEmergency,
//       status: status ?? this.status,
//       notes: notes ?? this.notes,
//       createdAt: createdAt ?? this.createdAt,
//       updatedAt: updatedAt ?? this.updatedAt,
//     );
//   }
// }

// @immutable
// class AppointmentsResponse {
//   final List<Appointment> appointments;
//   final Pagination pagination;

//   const AppointmentsResponse({
//     required this.appointments,
//     required this.pagination,
//   });

//   factory AppointmentsResponse.fromJson(Map<String, dynamic> json) {
//     return AppointmentsResponse(
//       appointments: (json['appointments'] as List)
//           .map((appointment) => Appointment.fromJson(appointment))
//           .toList(),
//       pagination: Pagination.fromJson(json['pagination']),
//     );
//   }
// }

// @immutable
// class Pagination {
//   final int page;
//   final int limit;
//   final int total;
//   final int pages;

//   const Pagination({
//     required this.page,
//     required this.limit,
//     required this.total,
//     required this.pages,
//   });

//   factory Pagination.fromJson(Map<String, dynamic> json) {
//     return Pagination(
//       page: json['page'] ?? 1,
//       limit: json['limit'] ?? 10,
//       total: json['total'] ?? 0,
//       pages: json['pages'] ?? 1,
//     );
//   }
// }

// @immutable
// class AppointmentStats {
//   final int scheduled;
//   final int completed;
//   final int today;
//   final int cancelled;
//   final int total;

//   const AppointmentStats({
//     required this.scheduled,
//     required this.completed,
//     required this.today,
//     required this.cancelled,
//     required this.total,
//   });

//   factory AppointmentStats.fromJson(Map<String, dynamic> json) {
//     return AppointmentStats(
//       scheduled: json['scheduled'] ?? 0,
//       completed: json['completed'] ?? 0,
//       today: json['today'] ?? 0,
//       cancelled: json['cancelled'] ?? 0,
//       total: json['total'] ?? 0,
//     );
//   }
// }

// @immutable
// class Doctor {
//   final String id;
//   final String name;
//   final String specialization;
//   final String email;
//   final String phone;
//   final bool isAvailable;
//   final int maxDailyAppointments;
//   final List<String> availableDays;

//   const Doctor({
//     required this.id,
//     required this.name,
//     required this.specialization,
//     required this.email,
//     required this.phone,
//     required this.isAvailable,
//     required this.maxDailyAppointments,
//     required this.availableDays,
//   });

//   factory Doctor.fromJson(Map<String, dynamic> json) {
//     return Doctor(
//       id: json['id'].toString(),
//       name: json['full_name'] ?? '',
//       specialization: json['specialization'] ?? '',
//       email: json['email'] ?? '',
//       phone: json['phone'] ?? '',
//       isAvailable: json['is_available'] == 1 || json['is_available'] == true,
//       maxDailyAppointments: json['max_daily_appointments'] ?? 8,
//       availableDays: json['available_days'] != null 
//           ? List<String>.from(json['available_days'])
//           : ['monday', 'tuesday', 'wednesday', 'thursday', 'friday'],
//     );
//   }
// }

// lib/core/models/appointment_model.dart - UPDATED FOR NEW WORKFLOW
import 'package:flutter/foundation.dart';

@immutable
class Appointment {
  final String id;
  final String patientId;
  final String patientName;
  final String patientRecordId;
  final String medicalStaffId;
  final String medicalStaffName;
  final String staffType;
  final String specialization;
  final DateTime appointmentDate;
  final String appointmentType;
  final String reason;
  final bool isEmergency;
  final String status;
  final String paymentStatus;
  final double amount;
  final double paidAmount;
  final String notes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? billingPaymentStatus;
  final double? billingAmount;

  const Appointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.patientRecordId,
    required this.medicalStaffId,
    required this.medicalStaffName,
    required this.staffType,
    required this.specialization,
    required this.appointmentDate,
    required this.appointmentType,
    required this.reason,
    required this.isEmergency,
    required this.status,
    required this.paymentStatus,
    required this.amount,
    required this.paidAmount,
    required this.notes,
    required this.createdAt,
    this.updatedAt,
    this.billingPaymentStatus,
    this.billingAmount,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'].toString(),
      patientId: json['patient_id'].toString(),
      patientName: json['patient_name'] ?? '',
      patientRecordId: json['patient_record_id'] ?? '',
      medicalStaffId: json['medical_staff_id'].toString(),
      medicalStaffName: json['medical_staff_name'] ?? '',
      staffType: json['staff_type'] ?? '',
      specialization: json['specialization'] ?? '',
      appointmentDate: DateTime.parse(json['appointment_date']),
      appointmentType: json['appointment_type'] ?? 'consultation',
      reason: json['reason'] ?? '',
      isEmergency: json['is_emergency'] == 1 || json['is_emergency'] == true,
      status: json['status'] ?? 'pending_payment',
      paymentStatus: json['payment_status'] ?? 'pending',
      amount: (json['amount'] ?? 0).toDouble(),
      paidAmount: (json['paid_amount'] ?? 0).toDouble(),
      notes: json['notes'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
      billingPaymentStatus: json['billing_payment_status'],
      billingAmount: json['billing_amount'] != null ? (json['billing_amount'] as num).toDouble() : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'patient_name': patientName,
      'patient_record_id': patientRecordId,
      'medical_staff_id': medicalStaffId,
      'medical_staff_name': medicalStaffName,
      'staff_type': staffType,
      'specialization': specialization,
      'appointment_date': appointmentDate.toIso8601String(),
      'appointment_type': appointmentType,
      'reason': reason,
      'is_emergency': isEmergency,
      'status': status,
      'payment_status': paymentStatus,
      'amount': amount,
      'paid_amount': paidAmount,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'billing_payment_status': billingPaymentStatus,
      'billing_amount': billingAmount,
    };
  }

  // Helper methods
  bool get isPendingPayment => status == 'pending_payment';
  bool get isConfirmed => status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isRefunded => status == 'refunded';

  bool get isPaymentPending => paymentStatus == 'pending';
  bool get isPaymentPaid => paymentStatus == 'paid';
  bool get isPaymentRefunded => paymentStatus == 'refunded';

  String get statusDisplay {
    switch (status) {
      case 'pending_payment':
        return 'Pending Payment';
      case 'confirmed':
        return 'Confirmed';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'refunded':
        return 'Refunded';
      case 'no_show':
        return 'No Show';
      default:
        return status;
    }
  }

  String get paymentStatusDisplay {
    switch (paymentStatus) {
      case 'pending':
        return 'Pending';
      case 'partial':
        return 'Partial';
      case 'paid':
        return 'Paid';
      case 'refunded':
        return 'Refunded';
      default:
        return paymentStatus;
    }
  }

  bool get canBeConfirmed => isPendingPayment && isPaymentPaid;
  bool get canBeCancelled => isPendingPayment || isConfirmed;
  bool get canBeRefunded => (isConfirmed || isCompleted) && isPaymentPaid;

  Appointment copyWith({
    String? id,
    String? patientId,
    String? patientName,
    String? patientRecordId,
    String? medicalStaffId,
    String? medicalStaffName,
    String? staffType,
    String? specialization,
    DateTime? appointmentDate,
    String? appointmentType,
    String? reason,
    bool? isEmergency,
    String? status,
    String? paymentStatus,
    double? amount,
    double? paidAmount,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? billingPaymentStatus,
    double? billingAmount,
  }) {
    return Appointment(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientRecordId: patientRecordId ?? this.patientRecordId,
      medicalStaffId: medicalStaffId ?? this.medicalStaffId,
      medicalStaffName: medicalStaffName ?? this.medicalStaffName,
      staffType: staffType ?? this.staffType,
      specialization: specialization ?? this.specialization,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      appointmentType: appointmentType ?? this.appointmentType,
      reason: reason ?? this.reason,
      isEmergency: isEmergency ?? this.isEmergency,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      billingPaymentStatus: billingPaymentStatus ?? this.billingPaymentStatus,
      billingAmount: billingAmount ?? this.billingAmount,
    );
  }
}

@immutable
class AppointmentsResponse {
  final List<Appointment> appointments;
  final Pagination pagination;

  const AppointmentsResponse({
    required this.appointments,
    required this.pagination,
  });

  factory AppointmentsResponse.fromJson(Map<String, dynamic> json) {
    return AppointmentsResponse(
      appointments: (json['appointments'] as List)
          .map((appointment) => Appointment.fromJson(appointment))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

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

@immutable
class AppointmentStats {
  final int pendingPayment;
  final int confirmed;
  final int completed;
  final int today;
  final int cancelled;
  final int total;

  const AppointmentStats({
    required this.pendingPayment,
    required this.confirmed,
    required this.completed,
    required this.today,
    required this.cancelled,
    required this.total,
  });

  factory AppointmentStats.fromJson(Map<String, dynamic> json) {
    return AppointmentStats(
      pendingPayment: json['pending_payment'] ?? 0,
      confirmed: json['confirmed'] ?? 0,
      completed: json['completed'] ?? 0,
      today: json['today'] ?? 0,
      cancelled: json['cancelled'] ?? 0,
      total: json['total'] ?? 0,
    );
  }
}