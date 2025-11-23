// lib/core/models/appointment_model.dart - COMPLETELY REFACTORED
import 'package:flutter/material.dart';
import 'package:hospital_management_client/core/models/common_models.dart';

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
  final String? appointmentTime;
  final String type;
  final String reason;
  final bool isEmergency;
  final String status;
  final String billingStatus;
  final double serviceFee;
  final String? serviceType;
  final String notes;
  final String createdById;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // REFACTORED: Bill-related fields now match database
  final bool hasBill;
  final int? billId;
  final String? billNumber;
  final String? billPaymentStatus;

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
    this.appointmentTime,
    required this.type,
    required this.reason,
    required this.isEmergency,
    required this.status,
    required this.billingStatus,
    required this.serviceFee,
    this.serviceType,
    required this.notes,
    required this.createdById,
    required this.createdAt,
    this.updatedAt,

    // REFACTORED: Bill fields
    required this.hasBill,
    this.billId,
    this.billNumber,
    this.billPaymentStatus,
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
      appointmentTime: json['appointment_time'],
      type: json['type'] ?? 'consultation',
      reason: json['reason'] ?? '',
      isEmergency: json['is_emergency'] == 1 || json['is_emergency'] == true,
      status: json['status'] ?? 'pending',
      billingStatus: json['billing_status'] ?? 'unbilled',
      serviceFee: (json['service_fee'] ?? 0).toDouble(),
      serviceType: json['service_type'],
      notes: json['notes'] ?? '',
      createdById: json['created_by_id'].toString(),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,

      // REFACTORED: Bill fields now match database structure
      hasBill: json['has_bill'] == 1 || json['has_bill'] == true,
      billId: json['bill_id'] != null
          ? int.tryParse(json['bill_id'].toString())
          : null,
      billNumber: json['bill_number'],
      billPaymentStatus: json['bill_payment_status'],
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
      'appointment_date': appointmentDate.toIso8601String().split('T')[0],
      'appointment_time': appointmentTime,
      'type': type,
      'reason': reason,
      'is_emergency': isEmergency,
      'status': status,
      'billing_status': billingStatus,
      'service_fee': serviceFee,
      'service_type': serviceType,
      'notes': notes,
      'created_by_id': createdById,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'has_bill': hasBill,
      'bill_id': billId,
      'bill_number': billNumber,
      'bill_payment_status': billPaymentStatus,
    };
  }

  // Helper methods for status
  bool get isPending => status == 'pending';
  bool get isScheduled => status == 'scheduled';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  // Billing status helpers - UPDATED
  bool get isUnbilled => billingStatus == 'unbilled';
  bool get isBilled => billingStatus == 'billed';
  bool get isPaid => billingStatus == 'paid';
  bool get isRefunded => billingStatus == 'refunded';

  // Combined status helpers - REFACTORED
  bool get requiresBilling => serviceFee > 0 && isUnbilled;
  bool get canProcessPayment => serviceFee > 0 && (isUnbilled || isBilled);
  bool get canGenerateBill => serviceFee > 0 && isUnbilled && !hasBill;
  bool get hasActiveBill => hasBill && billId != null;

  // Status display
  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'scheduled':
        return 'Scheduled';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'no_show':
        return 'No Show';
      default:
        return status;
    }
  }

  // Billing status display
  String get billingStatusDisplay {
    switch (billingStatus) {
      case 'unbilled':
        return 'Unbilled';
      case 'billed':
        return 'Billed';
      case 'paid':
        return 'Paid';
      case 'refunded':
        return 'Refunded';
      default:
        return billingStatus;
    }
  }

  // Status colors
  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'scheduled':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'no_show':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  // Billing status color
  Color get billingStatusColor {
    switch (billingStatus) {
      case 'unbilled':
        return Colors.orange;
      case 'billed':
        return Colors.blue;
      case 'paid':
        return Colors.green;
      case 'refunded':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Appointment type display
  String get typeDisplay {
    switch (type) {
      case 'consultation':
        return 'Consultation';
      case 'checkup':
        return 'Checkup';
      case 'follow_up':
        return 'Follow Up';
      case 'emergency':
        return 'Emergency';
      case 'nurse_service':
        return 'Nurse Service';
      default:
        return type;
    }
  }

  // Business logic methods - REFACTORED
  bool get canBeScheduled => isPending && (isPaid || serviceFee == 0);
  bool get canBeCancelled => isPending || isScheduled;
  bool get canProcessRefund => isCancelled && isPaid;
  bool get canEdit => isPending;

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
    String? appointmentTime,
    String? type,
    String? reason,
    bool? isEmergency,
    String? status,
    String? billingStatus,
    double? serviceFee,
    String? serviceType,
    String? notes,
    String? createdById,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? hasBill,
    int? billId,
    String? billNumber,
    String? billPaymentStatus,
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
      appointmentTime: appointmentTime ?? this.appointmentTime,
      type: type ?? this.type,
      reason: reason ?? this.reason,
      isEmergency: isEmergency ?? this.isEmergency,
      status: status ?? this.status,
      billingStatus: billingStatus ?? this.billingStatus,
      serviceFee: serviceFee ?? this.serviceFee,
      serviceType: serviceType ?? this.serviceType,
      notes: notes ?? this.notes,
      createdById: createdById ?? this.createdById,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hasBill: hasBill ?? this.hasBill,
      billId: billId ?? this.billId,
      billNumber: billNumber ?? this.billNumber,
      billPaymentStatus: billPaymentStatus ?? this.billPaymentStatus,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Appointment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Supporting classes remain the same but work with refactored Appointment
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
class AppointmentStats {
  final int pending;
  final int scheduled;
  final int completed;
  final int cancelled;
  final int today;
  final int total;
  final int unbilled;
  final int billed;
  final int paid;

  const AppointmentStats({
    required this.pending,
    required this.scheduled,
    required this.completed,
    required this.cancelled,
    required this.today,
    required this.total,
    required this.unbilled,
    required this.billed,
    required this.paid,
  });

  factory AppointmentStats.fromJson(Map<String, dynamic> json) {
    return AppointmentStats(
      pending: json['pending'] ?? 0,
      scheduled: json['scheduled'] ?? 0,
      completed: json['completed'] ?? 0,
      cancelled: json['cancelled'] ?? 0,
      today: json['today'] ?? 0,
      total: json['total'] ?? 0,
      unbilled: json['unbilled'] ?? 0,
      billed: json['billed'] ?? 0,
      paid: json['paid'] ?? 0,
    );
  }
}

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