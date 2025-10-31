// lib/core/models/appointment_model.dart - UPDATED WITH BILL FIELDS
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

  // Bill-related fields
  final int? billId;
  final String? billNumber;
  final String? billStatus;
  final double? paidAmount;
  final double? balanceAmount;
  final String? paymentMethod;
  final DateTime? paymentDate;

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
    this.billId,
    this.billNumber,
    this.billStatus,
    this.paidAmount,
    this.balanceAmount,
    this.paymentMethod,
    this.paymentDate,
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
      billId: json['bill_id'],
      billNumber: json['bill_number'],
      billStatus: json['bill_status'],
      paidAmount: json['paid_amount'] != null ? (json['paid_amount'] as num).toDouble() : null,
      balanceAmount: json['balance_amount'] != null ? (json['balance_amount'] as num).toDouble() : null,
      paymentMethod: json['payment_method'],
      paymentDate: json['payment_date'] != null ? DateTime.parse(json['payment_date']) : null,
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
      
      // Bill-related fields
      'bill_id': billId,
      'bill_number': billNumber,
      'bill_status': billStatus,
      'paid_amount': paidAmount,
      'balance_amount': balanceAmount,
      'payment_method': paymentMethod,
      'payment_date': paymentDate?.toIso8601String(),
    };
  }

  // Helper methods for new status workflow
  bool get isPending => status == 'pending';
  bool get isScheduled => status == 'scheduled';
  bool get isCancelled => status == 'cancelled';
  bool get isRefunded => status == 'refunded';

  // Bill status helper methods
  bool get hasBill => billId != null;
  bool get isBillPending => billStatus == 'pending';
  bool get isBillPaid => billStatus == 'paid';
  bool get isBillPartial => billStatus == 'partial';
  bool get isBillOverdue => billStatus == 'overdue';
  bool get isBillRefunded => billStatus == 'refunded';
  bool get isBillCancelled => billStatus == 'cancelled';

  // Combined status helpers
  bool get canProcessPayment => isPending && hasBill && isBillPending;
  bool get canProcessRefund => isScheduled && hasBill && (isBillPaid || isBillPartial);
  bool get requiresPayment => isPending && (!hasBill || isBillPending);
  bool get isFullyPaid => hasBill && isBillPaid && balanceAmount == 0;
  bool get hasOutstandingBalance => hasBill && (balanceAmount ?? 0) > 0;

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'scheduled':
        return 'Scheduled';
      case 'cancelled':
        return 'Cancelled';
      case 'refunded':
        return 'Refunded';
      default:
        return status;
    }
  }

  String get billStatusDisplay {
    if (!hasBill) return 'No Bill';
    
    switch (billStatus) {
      case 'pending':
        return 'Pending Payment';
      case 'paid':
        return 'Paid';
      case 'partial':
        return 'Partial Payment';
      case 'overdue':
        return 'Overdue';
      case 'refunded':
        return 'Refunded';
      case 'cancelled':
        return 'Cancelled';
      default:
        return billStatus ?? 'Unknown';
    }
  }

  // Status change permissions
  bool get canBeScheduled => isPending && hasBill && (isBillPaid || isBillPartial);
  bool get canBeCancelled => isPending || isScheduled;
  bool get canBeRefunded => isScheduled && hasBill && (isBillPaid || isBillPartial);

  // Color coding for status
  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'scheduled':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Color get billStatusColor {
    if (!hasBill) return Colors.grey;
    
    switch (billStatus) {
      case 'pending':
        return Colors.orange;
      case 'paid':
        return Colors.green;
      case 'partial':
        return Colors.blue;
      case 'overdue':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  // Payment status display
  String get paymentStatusDisplay {
    if (!hasBill) return 'No Bill Generated';
    
    if (isBillPaid) {
      return 'Fully Paid';
    } else if (isBillPartial) {
      return 'Partial Payment (${paidAmount?.toStringAsFixed(2)} SDG / ${serviceFee.toStringAsFixed(2)} SDG)';
    } else if (isBillPending) {
      return 'Payment Pending';
    } else if (isBillOverdue) {
      return 'Payment Overdue';
    } else {
      return billStatusDisplay;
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
      case 'minor':
        return 'Minor Procedure';
      case 'medium':
        return 'Medium Procedure';
      case 'major':
        return 'Major Procedure';
      default:
        return type;
    }
  }

  // Payment method display
  String get paymentMethodDisplay {
    switch (paymentMethod) {
      case 'cash':
        return 'Cash';
      case 'mobile_banking':
        return 'Mobile Banking';
      case 'card':
        return 'Card';
      case 'insurance':
        return 'Insurance';
      case 'online':
        return 'Online';
      default:
        return paymentMethod ?? 'Not Paid';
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
    
    // Bill-related fields
    int? billId,
    String? billNumber,
    String? billStatus,
    double? paidAmount,
    double? balanceAmount,
    String? paymentMethod,
    DateTime? paymentDate,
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
      
      // Bill-related fields
      billId: billId ?? this.billId,
      billNumber: billNumber ?? this.billNumber,
      billStatus: billStatus ?? this.billStatus,
      paidAmount: paidAmount ?? this.paidAmount,
      balanceAmount: balanceAmount ?? this.balanceAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
    );
  }

  // Helper to check if appointment can proceed to scheduled status
  bool get canProceedToScheduled {
    return isPending && hasBill && (isBillPaid || isBillPartial);
  }

  // Helper to get payment progress (0.0 to 1.0)
  double get paymentProgress {
    if (!hasBill || serviceFee == 0) return 0.0;
    return (paidAmount ?? 0) / serviceFee;
  }

  // Helper to check if payment is complete
  bool get isPaymentComplete {
    return hasBill && isBillPaid && (balanceAmount ?? 0) <= 0;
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
  final int today;
  final int total;

  // Bill-related stats
  final int pendingPayments;
  final int paidAppointments;
  final int overduePayments;

  const AppointmentStats({
    required this.pending,
    required this.scheduled,
    required this.cancelled,
    required this.today,
    required this.total,
    required this.pendingPayments,
    required this.paidAppointments,
    required this.overduePayments,
  });

  factory AppointmentStats.fromJson(Map<String, dynamic> json) {
    return AppointmentStats(
      pending: json['pending'] ?? 0,
      scheduled: json['scheduled'] ?? 0,
      cancelled: json['cancelled'] ?? 0,
      today: json['today'] ?? 0,
      total: json['total'] ?? 0,
      pendingPayments: json['pending_payments'] ?? 0,
      paidAppointments: json['paid_appointments'] ?? 0,
      overduePayments: json['overdue_payments'] ?? 0,
    );
  }

  // Helper method to get total revenue (you might want to fetch this from billing stats)
  double get estimatedRevenue => paidAppointments * 150.0; // Example calculation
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

  // Bill-related fields for history
  final String? billNumber;
  final double? amount;
  final String? paymentStatus;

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
    
    // Bill-related fields
    this.billNumber,
    this.amount,
    this.paymentStatus,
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
      
      // Bill-related fields
      billNumber: json['bill_number'],
      amount: json['amount'] != null ? (json['amount'] as num).toDouble() : null,
      paymentStatus: json['payment_status'],
    );
  }

  // Helper methods for bill status in history
  bool get hasBill => billNumber != null;
  bool get isBillPaid => paymentStatus == 'paid';
  String get paymentStatusDisplay {
    if (!hasBill) return 'No Bill';
    return paymentStatus?.replaceAll('_', ' ').toTitleCase() ?? 'Unknown';
  }
}

// Extension for string title case
extension StringExtension on String {
  String toTitleCase() {
    return split(' ').map((str) => str.isNotEmpty ? '${str[0].toUpperCase()}${str.substring(1).toLowerCase()}' : '').join(' ');
  }
}