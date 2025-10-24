// // lib/core/providers/doctors_provider.dart
// import 'package:flutter/widgets.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
// import 'package:hospital_management_client/core/services/api_service.dart';

// class DoctorsProvider extends StateNotifier<List<Doctor>> {
//   final ApiService _apiService = ApiService();

//   DoctorsProvider() : super([]);

//   Future<void> loadDoctors() async {
//     try {
//       final response = await _apiService.get('/medical-professionals/doctors');
      
//       // Handle the API response structure correctly
//       if (response.data is Map<String, dynamic>) {
//         final data = response.data as Map<String, dynamic>;
        
//         // Extract the doctors list from the response
//         if (data.containsKey('doctors') && data['doctors'] is List) {
//           final doctorsList = data['doctors'] as List;
//           final doctors = doctorsList
//               .map((item) => Doctor.fromJson(item))
//               .toList();
//           state = doctors;
//           debugPrint('✅ Loaded ${doctors.length} doctors from API');
//         } else {
//           debugPrint('❌ No doctors array found in response');
//           state = _getDummyDoctors();
//         }
//       } else {
//         debugPrint('❌ Unexpected response format: ${response.data.runtimeType}');
//         state = _getDummyDoctors();
//       }
//     } catch (e) {
//       debugPrint('❌ Error loading doctors: $e');
//       // Fallback to dummy data
//       state = _getDummyDoctors();
//     }
//   }

//   List<Doctor> _getDummyDoctors() {
//     return [
//       Doctor(
//         id: '1',
//         userId: '1',
//         name: 'Dr. John Smith',
//         specialization: 'Cardiology',
//         licenseNumber: 'LIC12345',
//         qualifications: 'MD, Board Certified',
//         yearsOfExperience: 15,
//         consultationFee: 150.0,
//         isAvailable: true,
//         email: 'drjohn@hospital.com',
//         phone: '+1234567890',
//       ),
//       Doctor(
//         id: '2',
//         userId: '2',
//         name: 'Dr. Sarah Johnson',
//         specialization: 'Neurology',
//         licenseNumber: 'LIC12346',
//         qualifications: 'MD, PhD',
//         yearsOfExperience: 12,
//         consultationFee: 120.0,
//         isAvailable: true,
//         email: 'drsarah@hospital.com',
//         phone: '+1234567891',
//       ),
//       Doctor(
//         id: '3',
//         userId: '3',
//         name: 'Dr. Michael Chen',
//         specialization: 'Orthopedics',
//         licenseNumber: 'LIC12347',
//         qualifications: 'MD, Board Certified',
//         yearsOfExperience: 8,
//         consultationFee: 100.0,
//         isAvailable: false,
//         email: 'drmichael@hospital.com',
//         phone: '+1234567892',
//       ),
//     ];
//   }
// }

// final doctorsProvider = StateNotifierProvider<DoctorsProvider, List<Doctor>>((ref) {
//   final provider = DoctorsProvider();
//   provider.loadDoctors();
//   return provider;
// });