import 'dart:convert';

import 'package:flutter/material.dart';

@immutable
class MedicalStaff {
  final String id;
  final String userId;
  final String name;
  final String staffType; // 'doctor', 'nurse', 'anesthesiologist', etc.
  final String? specialization;
  final String? department;
  final String? licenseNumber;
  final String? employeeId;
  final String? qualifications;
  final int yearsOfExperience;
  final double consultationFee;
  final bool isAvailable;
  final String? email;
  final String? phone;
  final String? departmentName;
  final List<String> availableDays;
  final String availableTimeStart;
  final String availableTimeEnd;
  final int maxDailyAppointments;
  final int currentDailyAppointments;
  final String? shift;
  final double rating;
  final int totalAppointments;

  const MedicalStaff({
    required this.id,
    required this.userId,
    required this.name,
    required this.staffType,
    this.specialization,
    this.department,
    this.licenseNumber,
    this.employeeId,
    this.qualifications,
    required this.yearsOfExperience,
    required this.consultationFee,
    required this.isAvailable,
    this.email,
    this.phone,
    this.departmentName,
    this.availableDays = const [],
    this.availableTimeStart = '09:00',
    this.availableTimeEnd = '17:00',
    this.maxDailyAppointments = 8,
    this.currentDailyAppointments = 0,
    this.shift,
    this.rating = 0.0,
    this.totalAppointments = 0,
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
      name: json['full_name'] ?? json['name'] ?? '',
      staffType: json['staff_type'] ?? '',
      specialization: json['specialization'],
      department: json['department'],
      licenseNumber: json['license_number'],
      employeeId: json['employee_id'],
      qualifications: json['qualifications'],
      yearsOfExperience: json['years_of_experience'] ?? 0,
      consultationFee: (json['consultation_fee'] ?? 0).toDouble(),
      isAvailable: json['is_available'] == 1 || json['is_available'] == true,
      email: json['email'],
      phone: json['phone'],
      departmentName: json['department_name'],
      availableDays: availableDays,
      availableTimeStart: json['available_time_start'] ?? '09:00',
      availableTimeEnd: json['available_time_end'] ?? '17:00',
      maxDailyAppointments: json['max_daily_appointments'] ?? 8,
      currentDailyAppointments: json['current_appointments'] ?? 0,
      shift: json['shift'],
      rating: (json['rating'] ?? 0.0).toDouble(),
      totalAppointments: json['total_appointments'] ?? 0,
    );
  }

  bool get isDoctor => staffType == 'doctor';
  bool get isNurse => staffType == 'nurse';

  int get availableSlots => maxDailyAppointments - currentDailyAppointments;
  bool get hasAvailableSlots => availableSlots > 0;
  double get availabilityPercentage {
    if (maxDailyAppointments == 0) return 0.0;
    return (availableSlots / maxDailyAppointments) * 100;
  }
}

@immutable
class PatientHistory {
  final String id;
  final String patientId;
  final String serviceType; // 'appointment', 'admission', 'operation', etc.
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