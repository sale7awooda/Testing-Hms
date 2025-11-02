// lib/core/models/appointment_model.dart - SEPARATED FROM BILLING
import 'package:flutter/material.dart';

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
  final double serviceFee;
  final String? serviceType;
  final String notes;
  final String createdById;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Bill-related fields - SEPARATED
  final bool hasBill;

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
    required this.serviceFee,
    this.serviceType,
    required this.notes,
    required this.createdById,
    required this.createdAt,
    this.updatedAt,
    
    // Bill-related fields
    required this.hasBill,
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
      serviceFee: (json['service_fee'] ?? 0).toDouble(),
      serviceType: json['service_type'],
      notes: json['notes'] ?? '',
      createdById: json['created_by_id'].toString(),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
      
      // Bill-related fields
      hasBill: json['has_bill'] == 1 || json['has_bill'] == true,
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
      'service_fee': serviceFee,
      'service_type': serviceType,
      'notes': notes,
      'created_by_id': createdById,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'has_bill': hasBill,
    };
  }

  // Helper methods for status
  bool get isPending => status == 'pending';
  bool get isScheduled => status == 'scheduled';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  // Combined status helpers
  bool get requiresBilling => serviceFee > 0 && !hasBill;
  bool get canGenerateBill => isPending && serviceFee > 0 && !hasBill;

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'scheduled':
        return 'Scheduled';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      default:
        return status;
    }
  }

  // Status change permissions
  bool get canBeScheduled => isPending;
  bool get canBeCancelled => isPending || isScheduled;
  bool get canBeCompleted => isScheduled;

  // Color coding for status
  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'scheduled':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  // Billing status display
  String get billingStatusDisplay {
    if (!hasBill && serviceFee > 0) {
      return 'Bill Required';
    } else if (hasBill) {
      return 'Bill Generated';
    } else {
      return 'No Bill Needed';
    }
  }

  Color get billingStatusColor {
    if (!hasBill && serviceFee > 0) {
      return Colors.orange;
    } else if (hasBill) {
      return Colors.green;
    } else {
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
    double? serviceFee,
    String? serviceType,
    String? notes,
    String? createdById,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? hasBill,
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
      serviceFee: serviceFee ?? this.serviceFee,
      serviceType: serviceType ?? this.serviceType,
      notes: notes ?? this.notes,
      createdById: createdById ?? this.createdById,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hasBill: hasBill ?? this.hasBill,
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
  final int pending;
  final int scheduled;
  final int cancelled;
  final int completed;
  final int today;
  final int total;

  const AppointmentStats({
    required this.pending,
    required this.scheduled,
    required this.cancelled,
    required this.completed,
    required this.today,
    required this.total,
  });

  factory AppointmentStats.fromJson(Map<String, dynamic> json) {
    return AppointmentStats(
      pending: json['pending'] ?? 0,
      scheduled: json['scheduled'] ?? 0,
      cancelled: json['cancelled'] ?? 0,
      completed: json['completed'] ?? 0,
      today: json['today'] ?? 0,
      total: json['total'] ?? 0,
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