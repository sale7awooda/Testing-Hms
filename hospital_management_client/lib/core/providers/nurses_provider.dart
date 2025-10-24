// // lib/core/providers/nurses_provider.dart
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
// import 'package:hospital_management_client/core/services/api_service.dart';

// class NursesProvider extends StateNotifier<List<Nurse>> {
//   final ApiService _apiService = ApiService();

//   NursesProvider() : super([]);

//   Future<void> loadNurses() async {
//     try {
//       final response = await _apiService.get('/medical-professionals/nurses');
//       final nurses = (response.data as List)
//           .map((item) => Nurse.fromJson(item))
//           .toList();
//       state = nurses;
//     } catch (e) {
//       debugPrint('Error loading nurses: $e');
//       // Fallback to dummy data
//       state = _getDummyNurses();
//     }
//   }

//   List<Nurse> _getDummyNurses() {
//     return [
//       Nurse(
//         id: '1',
//         userId: '4',
//         name: 'Emily Davis',
//         department: 'ICU',
//         licenseNumber: 'RN12345',
//         qualifications: 'RN, BSN',
//         yearsOfExperience: 5,
//         shift: 'morning',
//         isAvailable: true,
//         email: 'emily@hospital.com',
//         phone: '+1234567893',
//       ),
//       Nurse(
//         id: '2',
//         userId: '5',
//         name: 'Robert Wilson',
//         department: 'Emergency',
//         licenseNumber: 'RN12346',
//         qualifications: 'RN, MSN',
//         yearsOfExperience: 8,
//         shift: 'evening',
//         isAvailable: true,
//         email: 'robert@hospital.com',
//         phone: '+1234567894',
//       ),
//     ];
//   }
// }

// final nursesProvider = StateNotifierProvider<NursesProvider, List<Nurse>>((ref) {
//   final provider = NursesProvider();
//   provider.loadNurses();
//   return provider;
// });