import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';

@immutable
class MedicalStaff {
  final String id;
  final String fullName;
  final String staffType; // 'doctor', 'nurse', 'anesthesiologist', etc.
  final String? specialization;
  final String? department;
  final String? licenseNumber;
  final String employeeId;
  final String? qualifications;
  final int yearsOfExperience;
  final double consultationFee;
  final bool isAvailable;
  final String? email;
  final String? phone;
  final String? address;
  final List<String> availableDays;
  final String availableTimeStart;
  final String availableTimeEnd;
  final int maxDailyAppointments;
  final String? shift;

  const MedicalStaff({
    required this.id,
    required this.fullName,
    required this.staffType,
    this.specialization,
    this.department,
    this.licenseNumber,
    required this.employeeId,
    this.qualifications,
    required this.yearsOfExperience,
    required this.consultationFee,
    required this.isAvailable,
    this.email,
    this.phone,
    this.address,
    this.availableDays = const [],
    this.availableTimeStart = '09:00',
    this.availableTimeEnd = '17:00',
    this.maxDailyAppointments = 8,
    this.shift,
  });

  factory MedicalStaff.fromJson(Map<String, dynamic> json) {
    // Parse available days
    List<String> availableDays = [];
    if (json['available_days'] != null) {
      if (json['available_days'] is String) {
        try {
          final List<dynamic> days = jsonDecode(json['available_days']);
          availableDays = days.map((day) => day.toString()).toList();
        } catch (e) {
          availableDays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday'];
        }
      } else if (json['available_days'] is List) {
        availableDays = (json['available_days'] as List).map((day) => day.toString()).toList();
      }
    }

    return MedicalStaff(
      id: json['id'].toString(),
      fullName: json['full_name'] ?? '',
      staffType: json['staff_type'] ?? '',
      specialization: json['specialization'],
      department: json['department'],
      licenseNumber: json['license_number'],
      employeeId: json['employee_id'] ?? '',
      qualifications: json['qualifications'],
      yearsOfExperience: json['years_of_experience'] ?? 0,
      consultationFee: (json['consultation_fee'] ?? 0).toDouble(),
      isAvailable: json['is_available'] == 1 || json['is_available'] == true,
      email: json['email'],
      phone: json['phone'],
      address: json['address'],
      availableDays: availableDays,
      availableTimeStart: json['available_time_start'] ?? '09:00',
      availableTimeEnd: json['available_time_end'] ?? '17:00',
      maxDailyAppointments: json['max_daily_appointments'] ?? 8,
      shift: json['shift'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'staff_type': staffType,
      'specialization': specialization,
      'department': department,
      'license_number': licenseNumber,
      'employee_id': employeeId,
      'qualifications': qualifications,
      'years_of_experience': yearsOfExperience,
      'consultation_fee': consultationFee,
      'is_available': isAvailable,
      'email': email,
      'phone': phone,
      'address': address,
      'available_days': availableDays,
      'available_time_start': availableTimeStart,
      'available_time_end': availableTimeEnd,
      'max_daily_appointments': maxDailyAppointments,
      'shift': shift,
    };
  }

  bool get isDoctor => staffType == 'doctor';
  bool get isNurse => staffType == 'nurse';
  bool get isAnesthesiologist => staffType == 'anesthesiologist';
  bool get isTechnician => staffType == 'technician';
  bool get isMedicalAssistant => staffType == 'medical_assistant';

  String get staffTypeDisplay {
    switch (staffType) {
      case 'doctor':
        return 'Doctor';
      case 'nurse':
        return 'Nurse';
      case 'anesthesiologist':
        return 'Anesthesiologist';
      case 'technician':
        return 'Technician';
      case 'medical_assistant':
        return 'Medical Assistant';
      default:
        return staffType;
    }
  }

  // Service fee calculation based on staff type and service
  double calculateServiceFee(String serviceType) {
    if (isNurse) {
      switch (serviceType) {
        case 'nurse_service':
          return 50.00;
        case 'emergency':
          return 75.00;
        default:
          return consultationFee;
      }
    }
    return consultationFee;
  }

  MedicalStaff copyWith({
    String? id,
    String? fullName,
    String? staffType,
    String? specialization,
    String? department,
    String? licenseNumber,
    String? employeeId,
    String? qualifications,
    int? yearsOfExperience,
    double? consultationFee,
    bool? isAvailable,
    String? email,
    String? phone,
    String? address,
    List<String>? availableDays,
    String? availableTimeStart,
    String? availableTimeEnd,
    int? maxDailyAppointments,
    String? shift,
  }) {
    return MedicalStaff(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      staffType: staffType ?? this.staffType,
      specialization: specialization ?? this.specialization,
      department: department ?? this.department,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      employeeId: employeeId ?? this.employeeId,
      qualifications: qualifications ?? this.qualifications,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      consultationFee: consultationFee ?? this.consultationFee,
      isAvailable: isAvailable ?? this.isAvailable,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      availableDays: availableDays ?? this.availableDays,
      availableTimeStart: availableTimeStart ?? this.availableTimeStart,
      availableTimeEnd: availableTimeEnd ?? this.availableTimeEnd,
      maxDailyAppointments: maxDailyAppointments ?? this.maxDailyAppointments,
      shift: shift ?? this.shift,
    );
  }
}
// Add to MedicalStaff model
class NurseService {
  final String id;
  final String serviceName;
  final String serviceCode;
  final String description;
  final double baseFee;
  final int durationMinutes;
  final bool isActive;

  const NurseService({
    required this.id,
    required this.serviceName,
    required this.serviceCode,
    required this.description,
    required this.baseFee,
    required this.durationMinutes,
    required this.isActive,
  });

  factory NurseService.fromJson(Map<String, dynamic> json) {
    return NurseService(
      id: json['id'].toString(),
      serviceName: json['service_name'] ?? '',
      serviceCode: json['service_code'] ?? '',
      description: json['description'] ?? '',
      baseFee: (json['base_fee'] ?? 0).toDouble(),
      durationMinutes: json['duration_minutes'] ?? 30,
      isActive: json['is_active'] == 1 || json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'service_name': serviceName,
      'service_code': serviceCode,
      'description': description,
      'base_fee': baseFee,
      'duration_minutes': durationMinutes,
      'is_active': isActive,
    };
  }
}

@immutable
class MedicalStaffResponse {
  final List<MedicalStaff> medicalStaff;
  final Pagination pagination;

  const MedicalStaffResponse({
    required this.medicalStaff,
    required this.pagination,
  });

  factory MedicalStaffResponse.fromJson(Map<String, dynamic> json) {
    return MedicalStaffResponse(
      medicalStaff: (json['medical_staff'] as List)
          .map((staffJson) => MedicalStaff.fromJson(staffJson))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}