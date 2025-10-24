import 'package:hospital_management_client/core/models/patients_model.dart';

class Operation {
  final int id;
  final int patientId;
  final int surgeonId;
  final String operationType;
  final DateTime operationDate;
  final String operationTime;
  final int theaterId;
  final String? notes;
  final String? outcome;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Joined fields
  final String? patientName;
  final String? patientNumber;
  final String? surgeonName;
  final String? specialization;
  final String? theaterNumber;

  Operation({
    required this.id,
    required this.patientId,
    required this.surgeonId,
    required this.operationType,
    required this.operationDate,
    required this.operationTime,
    required this.theaterId,
    this.notes,
    this.outcome,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.patientName,
    this.patientNumber,
    this.surgeonName,
    this.specialization,
    this.theaterNumber,
  });

  factory Operation.fromJson(Map<String, dynamic> json) {
    return Operation(
      id: json['id'],
      patientId: json['patient_id'],
      surgeonId: json['surgeon_id'],
      operationType: json['operation_type'],
      operationDate: DateTime.parse(json['operation_date']),
      operationTime: json['operation_time'],
      theaterId: json['theater_id'],
      notes: json['notes'],
      outcome: json['outcome'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
      patientName: json['patient_name'],
      patientNumber: json['patient_id'],
      surgeonName: json['surgeon_name'],
      specialization: json['specialization'],
      theaterNumber: json['theater_number'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'surgeon_id': surgeonId,
      'operation_type': operationType,
      'operation_date': operationDate.toIso8601String().split('T')[0],
      'operation_time': operationTime,
      'theater_id': theaterId,
      'notes': notes,
    };
  }
}

class OperationsResponse {
  final List<Operation> operations;
  final Pagination pagination;

  OperationsResponse({
    required this.operations,
    required this.pagination,
  });

  factory OperationsResponse.fromJson(Map<String, dynamic> json) {
    return OperationsResponse(
      operations: (json['operations'] as List)
          .map((operation) => Operation.fromJson(operation))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class OperationStats {
  final int scheduled;
  final int completed;
  final int today;

  OperationStats({
    required this.scheduled,
    required this.completed,
    required this.today,
  });

  factory OperationStats.fromJson(Map<String, dynamic> json) {
    return OperationStats(
      scheduled: json['scheduled'],
      completed: json['completed'],
      today: json['today'],
    );
  }
}