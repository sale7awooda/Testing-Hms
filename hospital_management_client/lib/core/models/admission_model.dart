import 'package:hospital_management_client/core/models/patients_model.dart';

class Admission {
  final int id;
  final int patientId;
  final int roomId;
  final DateTime admissionDate;
  final DateTime? expectedDischarge;
  final DateTime? dischargeDate;
  final String diagnosis;
  final int? attendingDoctor;
  final String status;
  final String? dischargeSummary;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Joined fields
  final String? patientName;
  final String? patientNumber;
  final String? roomNumber;
  final String? doctorName;

  Admission({
    required this.id,
    required this.patientId,
    required this.roomId,
    required this.admissionDate,
    this.expectedDischarge,
    this.dischargeDate,
    required this.diagnosis,
    this.attendingDoctor,
    required this.status,
    this.dischargeSummary,
    required this.createdAt,
    this.updatedAt,
    this.patientName,
    this.patientNumber,
    this.roomNumber,
    this.doctorName,
  });

  factory Admission.fromJson(Map<String, dynamic> json) {
    return Admission(
      id: json['id'],
      patientId: json['patient_id'],
      roomId: json['room_id'],
      admissionDate: DateTime.parse(json['admission_date']),
      expectedDischarge: json['expected_discharge'] != null 
          ? DateTime.parse(json['expected_discharge']) 
          : null,
      dischargeDate: json['discharge_date'] != null 
          ? DateTime.parse(json['discharge_date']) 
          : null,
      diagnosis: json['diagnosis'],
      attendingDoctor: json['attending_doctor'],
      status: json['status'],
      dischargeSummary: json['discharge_summary'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
      patientName: json['full_name'],
      patientNumber: json['patient_number'],
      roomNumber: json['room_number'],
      doctorName: json['doctor_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'room_id': roomId,
      'admission_date': admissionDate.toIso8601String(),
      'expected_discharge': expectedDischarge?.toIso8601String(),
      'diagnosis': diagnosis,
      'attending_doctor': attendingDoctor,
      'discharge_summary': dischargeSummary,
    };
  }
}

class AdmissionsResponse {
  final List<Admission> admissions;
  final Pagination pagination;

  AdmissionsResponse({
    required this.admissions,
    required this.pagination,
  });

  factory AdmissionsResponse.fromJson(Map<String, dynamic> json) {
    return AdmissionsResponse(
      admissions: (json['admissions'] as List)
          .map((admission) => Admission.fromJson(admission))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class AdmissionStats {
  final int currentAdmissions;
  final int dischargedToday;
  final int availableRooms;

  AdmissionStats({
    required this.currentAdmissions,
    required this.dischargedToday,
    required this.availableRooms,
  });

  factory AdmissionStats.fromJson(Map<String, dynamic> json) {
    return AdmissionStats(
      currentAdmissions: json['current_admissions'],
      dischargedToday: json['discharged_today'],
      availableRooms: json['available_rooms'],
    );
  }
}