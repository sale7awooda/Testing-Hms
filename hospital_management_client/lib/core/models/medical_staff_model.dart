// lib/core/models/medical_professionals_model.dart - UPDATED
import 'dart:convert';
import 'package:flutter/foundation.dart';

// Unified Medical Staff model
@immutable
class MedicalStaff {
  final String id;
  final String userId;
  final String name;
  final String staffType;
  final String? email;
  final String? phone;
  final bool isAvailable;
  final String? licenseNumber;
  final String? employeeId;
  final String? specialization;
  final String? department;
  final String? qualifications;
  final int yearsOfExperience;
  final double consultationFee;
  final List<String> availableDays;
  final String availableTimeStart;
  final String availableTimeEnd;
  final int maxDailyAppointments;
  final double rating;
  final int totalAppointments;
  final String? shift;
  final String? departmentName;

  const MedicalStaff({
    required this.id,
    required this.userId,
    required this.name,
    required this.staffType,
    this.email,
    this.phone,
    required this.isAvailable,
    this.licenseNumber,
    this.employeeId,
    this.specialization,
    this.department,
    this.qualifications,
    required this.yearsOfExperience,
    required this.consultationFee,
    this.availableDays = const [],
    this.availableTimeStart = '09:00',
    this.availableTimeEnd = '17:00',
    this.maxDailyAppointments = 8,
    this.rating = 0.0,
    this.totalAppointments = 0,
    this.shift,
    this.departmentName,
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
      userId: json['user_id'].toString(),
      name: json['full_name'] ?? '',
      staffType: json['staff_type'] ?? '',
      email: json['email'],
      phone: json['phone'],
      isAvailable: json['is_available'] == 1 || json['is_available'] == true,
      licenseNumber: json['license_number'],
      employeeId: json['employee_id'],
      specialization: json['specialization'],
      department: json['department'],
      qualifications: json['qualifications'],
      yearsOfExperience: json['years_of_experience'] ?? 0,
      consultationFee: (json['consultation_fee'] ?? 0).toDouble(),
      availableDays: availableDays,
      availableTimeStart: json['available_time_start'] ?? '09:00',
      availableTimeEnd: json['available_time_end'] ?? '17:00',
      maxDailyAppointments: json['max_daily_appointments'] ?? 8,
      rating: (json['rating'] ?? 0.0).toDouble(),
      totalAppointments: json['total_appointments'] ?? 0,
      shift: json['shift'],
      departmentName: json['department_name'],
    );
  }

  // Helper methods
  bool get isDoctor => staffType == 'doctor';
  bool get isNurse => staffType == 'nurse';
  bool get isTechnician => staffType == 'technician';

  String get displayTitle {
    switch (staffType) {
      case 'doctor':
        return 'Dr. $name';
      case 'nurse':
        return 'Nurse $name';
      case 'technician':
        return 'Technician $name';
      default:
        return name;
    }
  }

  String get displaySpecialization {
    if (specialization?.isNotEmpty == true) return specialization!;
    if (department?.isNotEmpty == true) return department!;
    return staffType.toUpperCase();
  }

  MedicalStaff copyWith({
    String? id,
    String? userId,
    String? name,
    String? staffType,
    String? email,
    String? phone,
    bool? isAvailable,
    String? licenseNumber,
    String? employeeId,
    String? specialization,
    String? department,
    String? qualifications,
    int? yearsOfExperience,
    double? consultationFee,
    List<String>? availableDays,
    String? availableTimeStart,
    String? availableTimeEnd,
    int? maxDailyAppointments,
    double? rating,
    int? totalAppointments,
    String? shift,
    String? departmentName,
  }) {
    return MedicalStaff(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      staffType: staffType ?? this.staffType,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isAvailable: isAvailable ?? this.isAvailable,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      employeeId: employeeId ?? this.employeeId,
      specialization: specialization ?? this.specialization,
      department: department ?? this.department,
      qualifications: qualifications ?? this.qualifications,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      consultationFee: consultationFee ?? this.consultationFee,
      availableDays: availableDays ?? this.availableDays,
      availableTimeStart: availableTimeStart ?? this.availableTimeStart,
      availableTimeEnd: availableTimeEnd ?? this.availableTimeEnd,
      maxDailyAppointments: maxDailyAppointments ?? this.maxDailyAppointments,
      rating: rating ?? this.rating,
      totalAppointments: totalAppointments ?? this.totalAppointments,
      shift: shift ?? this.shift,
      departmentName: departmentName ?? this.departmentName,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MedicalStaff && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Medical Staff Response
class MedicalStaffResponse {
  final List<MedicalStaff> medicalStaff;

  const MedicalStaffResponse({required this.medicalStaff});

  factory MedicalStaffResponse.fromJson(Map<String, dynamic> json) {
    final staffList = (json['medical_staff'] as List)
        .map((item) => MedicalStaff.fromJson(item))
        .toList();
    return MedicalStaffResponse(medicalStaff: staffList);
  }
}

// Available Staff Response
class AvailableStaffResponse {
  final List<MedicalStaff> availableStaff;

  const AvailableStaffResponse({required this.availableStaff});

  factory AvailableStaffResponse.fromJson(Map<String, dynamic> json) {
    final staffList = (json['available_staff'] as List)
        .map((item) => MedicalStaff.fromJson(item))
        .toList();
    return AvailableStaffResponse(availableStaff: staffList);
  }
}