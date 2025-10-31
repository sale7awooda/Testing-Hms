class Patient {
  final int id;
  final String patientId;
  final String fullName;
  final String phone;
  final String address;
  final int age;
  final String gender;
  final String type;
  final String? symptoms;
  final String? medicalHistory;
  final bool hasInsurance;
  final String? insuranceDetails;
  final String? emergencyContacts;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Patient({
    required this.id,
    required this.patientId,
    required this.fullName,
    required this.phone,
    required this.address,
    required this.age,
    required this.gender,
    required this.type,
    this.symptoms,
    this.medicalHistory,
    required this.hasInsurance,
    this.insuranceDetails,
    this.emergencyContacts,
    required this.createdAt,
    this.updatedAt,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'],
      patientId: json['patient_id'],
      fullName: json['full_name'],
      phone: json['phone'],
      address: json['address'],
      age: json['age'],
      gender: json['gender'],
      type: json['type'],
      symptoms: json['symptoms'],
      medicalHistory: json['medical_history'],
      hasInsurance: json['has_insurance'] == 1,
      insuranceDetails: json['insurance_details'],
      emergencyContacts: json['emergency_contacts'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'phone': phone,
      'address': address,
      'age': age,
      'gender': gender,
      'type': type,
      'symptoms': symptoms,
      'medical_history': medicalHistory,
      'has_insurance': hasInsurance,
      'insurance_details': insuranceDetails,
      'emergency_contacts': emergencyContacts,
    };
  }
}

class PatientsResponse {
  final List<Patient> patients;
  final Pagination pagination;

  PatientsResponse({
    required this.patients,
    required this.pagination,
  });

  factory PatientsResponse.fromJson(Map<String, dynamic> json) {
    return PatientsResponse(
      patients: (json['patients'] as List)
          .map((patient) => Patient.fromJson(patient))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class Pagination {
  final int page;
  final int limit;
  final int total;
  final int pages;

  Pagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: json['page'],
      limit: json['limit'],
      total: json['total'],
      pages: json['pages'],
    );
  }
}