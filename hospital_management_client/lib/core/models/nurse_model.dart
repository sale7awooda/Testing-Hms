import 'package:hospital_management_client/core/models/patients_model.dart';

class Nurse {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String department;
  final String shift;
  final String? qualification;
  final String? licenseNumber;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Nurse({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.department,
    required this.shift,
    this.qualification,
    this.licenseNumber,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  factory Nurse.fromJson(Map<String, dynamic> json) {
    return Nurse(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      department: json['department'],
      shift: json['shift'],
      qualification: json['qualification'],
      licenseNumber: json['license_number'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'department': department,
      'shift': shift,
      'qualification': qualification,
      'license_number': licenseNumber,
    };
  }
}

class NursesResponse {
  final List<Nurse> nurses;
  final Pagination pagination;

  NursesResponse({
    required this.nurses,
    required this.pagination,
  });

  factory NursesResponse.fromJson(Map<String, dynamic> json) {
    return NursesResponse(
      nurses: (json['nurses'] as List)
          .map((nurse) => Nurse.fromJson(nurse))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class NurseAssignment {
  final int id;
  final int nurseId;
  final int patientId;
  final DateTime assignmentDate;
  final DateTime? completionDate;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Joined fields
  final String? nurseName;
  final String? patientName;
  final String? patientNumber;
  final String? roomNumber;
  final String? condition;

  NurseAssignment({
    required this.id,
    required this.nurseId,
    required this.patientId,
    required this.assignmentDate,
    this.completionDate,
    this.notes,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.nurseName,
    this.patientName,
    this.patientNumber,
    this.roomNumber,
    this.condition,
  });

  factory NurseAssignment.fromJson(Map<String, dynamic> json) {
    return NurseAssignment(
      id: json['id'],
      nurseId: json['nurse_id'],
      patientId: json['patient_id'],
      assignmentDate: DateTime.parse(json['assignment_date']),
      completionDate: json['completion_date'] != null 
          ? DateTime.parse(json['completion_date']) 
          : null,
      notes: json['notes'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
      nurseName: json['nurse_name'],
      patientName: json['patient_name'],
      patientNumber: json['patient_id'],
      roomNumber: json['room_number'],
      condition: json['condition'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nurse_id': nurseId,
      'patient_id': patientId,
      'assignment_date': assignmentDate.toIso8601String(),
      'notes': notes,
    };
  }
}

class NurseAssignmentsResponse {
  final List<NurseAssignment> assignments;
  final Pagination pagination;

  NurseAssignmentsResponse({
    required this.assignments,
    required this.pagination,
  });

  factory NurseAssignmentsResponse.fromJson(Map<String, dynamic> json) {
    return NurseAssignmentsResponse(
      assignments: (json['assignments'] as List)
          .map((assignment) => NurseAssignment.fromJson(assignment))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class NurseStats {
  final int activeNurses;
  final int activeAssignments;
  final List<dynamic> departments;

  NurseStats({
    required this.activeNurses,
    required this.activeAssignments,
    required this.departments,
  });

  factory NurseStats.fromJson(Map<String, dynamic> json) {
    return NurseStats(
      activeNurses: json['active_nurses'],
      activeAssignments: json['active_assignments'],
      departments: json['departments'],
    );
  }
}