// // lib/features/appointments/presentation/widgets/appointment_form_dialog.dart
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
// import 'package:hospital_management_client/core/models/patients_model.dart';
// import 'package:hospital_management_client/core/models/appointment_model.dart';
// import 'package:hospital_management_client/core/providers/appointment_provider.dart';
// import 'package:hospital_management_client/app/theme.dart';

// class AppointmentFormDialog extends ConsumerStatefulWidget {
//   final Appointment? appointment;
//   final List<Doctor> availableDoctors;
//   final List<Patient> allPatients;
//   final String selectedDate;

//   const AppointmentFormDialog({
//     super.key,
//     this.appointment,
//     required this.availableDoctors,
//     required this.allPatients,
//     required this.selectedDate,
//   });

//   @override
//   ConsumerState<AppointmentFormDialog> createState() => _AppointmentFormDialogState();
// }

// class _AppointmentFormDialogState extends ConsumerState<AppointmentFormDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final _searchController = TextEditingController();
//   final _notesController = TextEditingController();

//   Patient? _selectedPatient;
//   Doctor? _selectedDoctor;
//   String _selectedType = 'consultation';
//   String _selectedDate = '';
//   bool _isEmergency = false;

//   List<Patient> _filteredPatients = [];

//   @override
//   void initState() {
//     super.initState();
//     _selectedDate = widget.selectedDate;
//     _filteredPatients = widget.allPatients;
    
//     if (widget.appointment != null) {
//       _initializeFormWithAppointment();
//     }
//   }

//   void _initializeFormWithAppointment() {
//     final appointment = widget.appointment!;
//     _selectedPatient = widget.allPatients.firstWhere(
//       (patient) => patient.id == int.parse(appointment.patientId),
//       orElse: () => Patient(
//         id: int.parse(appointment.patientId),
//         fullName: appointment.patientName,
//         patientId: appointment.patientRecordId,
//         phone: '',
//         address: '',
//         age: 0,
//         gender: 'male',
//         type: 'outpatient',
//         symptoms: '',
//         medicalHistory: '',
//         createdAt: DateTime.now()
//       ),
//     );
//     _selectedDoctor = widget.availableDoctors.firstWhere(
//       (doctor) => doctor.id == appointment.doctorId,
//       orElse: () => Doctor(
//         id: appointment.doctorId,
//         name: appointment.doctorName,
//         specialization: appointment.specialization,
//         email: '',
//         phone: '',
//         isAvailable: true,
//         maxDailyAppointments: 8,
//         availableDays: [],
//       ),
//     );
//     _selectedType = appointment.type;
//     _isEmergency = appointment.isEmergency;
//     _notesController.text = appointment.notes;
//     _searchController.text = appointment.patientName;
//   }

//   void _filterPatients(String query) {
//     setState(() {
//       _filteredPatients = widget.allPatients.where((patient) {
//         final name = patient.fullName.toLowerCase();
//         final patientId = patient.patientId.toLowerCase();
//         final searchLower = query.toLowerCase();
//         return name.contains(searchLower) || patientId.contains(searchLower);
//       }).toList();
//     });
//   }

//   Future<void> _submitForm() async {
//     if (_formKey.currentState!.validate()) {
//       if (_selectedPatient == null) {
//         SmartDialog.showToast('please_select_patient'.tr());
//         return;
//       }
//       if (_selectedDoctor == null) {
//         SmartDialog.showToast('please_select_doctor'.tr());
//         return;
//       }

//       final appointmentData = {
//         'patient_id': _selectedPatient!.id,
//         'doctor_id': _selectedDoctor!.id,
//         'appointment_date': _selectedDate,
//         'type': _selectedType,
//         'reason': _notesController.text,
//         'is_emergency': _isEmergency,
//       };

//       SmartDialog.showLoading(msg: 'saving_appointment'.tr());

//       try {
//         final result = widget.appointment == null
//             ? await ref.read(appointmentProvider.notifier).createAppointment(appointmentData)
//             : await ref.read(appointmentProvider.notifier).updateAppointment(
//                   widget.appointment!.id,
//                   appointmentData,
//                 );

//         SmartDialog.dismiss();

//         if (result.isSuccess && mounted) {
//           SmartDialog.showToast(widget.appointment == null 
//               ? 'appointment_created'.tr() 
//               : 'appointment_updated'.tr());
//           Navigator.of(context).pop();
//         } else if (mounted) {
//           SmartDialog.showToast(result.error);
//         }
//       } catch (e) {
//         SmartDialog.dismiss();
//         if (mounted) {
//           SmartDialog.showToast('error_saving_appointment'.tr());
//         }
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Dialog(
//       insetPadding: const EdgeInsets.all(20),
//       child: Container(
//         width: 600,
//         padding: const EdgeInsets.all(24),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 widget.appointment == null ? 'book_appointment'.tr() : 'edit_appointment'.tr(),
//                 style: AppTextStyles.heading2,
//               ),
//               const SizedBox(height: 24),
              
//               // Patient Search
//               _buildPatientSearch(),
//               const SizedBox(height: 16),
              
//               // Available Doctors Grid
//               _buildDoctorsGrid(),
//               const SizedBox(height: 16),
              
//               // Appointment Type
//               _buildAppointmentType(),
//               const SizedBox(height: 16),
              
//               // Emergency Toggle
//               _buildEmergencyToggle(),
//               const SizedBox(height: 16),
              
//               // Notes
//               _buildNotesField(),
//               const SizedBox(height: 24),
              
//               // Actions
//               _buildActionButtons(),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildPatientSearch() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'select_patient'.tr(),
//           style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
//         ),
//         const SizedBox(height: 8),
//         TextFormField(
//           controller: _searchController,
//           decoration: InputDecoration(
//             hintText: 'search_patient_name_id'.tr(),
//             prefixIcon: const Icon(Icons.search),
//             border: OutlineInputBorder(
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//           ),
//           onChanged: _filterPatients,
//         ),
//         if (_filteredPatients.isNotEmpty) ...[
//           const SizedBox(height: 8),
//           Container(
//             constraints: const BoxConstraints(maxHeight: 200),
//             decoration: BoxDecoration(
//               border: Border.all(color: AppColors.grey400),
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//             child: ListView.builder(
//               shrinkWrap: true,
//               itemCount: _filteredPatients.length,
//               itemBuilder: (context, index) {
//                 final patient = _filteredPatients[index];
//                 return ListTile(
//                   title: Text(patient.fullName),
//                   subtitle: Text('ID: ${patient.patientId}'),
//                   trailing: Text('${patient.age} yrs, ${patient.gender.tr()}'),
//                   onTap: () {
//                     setState(() {
//                       _selectedPatient = patient;
//                       _searchController.text = patient.fullName;
//                       _filteredPatients = [];
//                     });
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//         if (_selectedPatient != null) ...[
//           const SizedBox(height: 8),
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: AppColors.primary.withValues(alpha: 0.1),
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.person, color: AppColors.primary),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         _selectedPatient!.fullName,
//                         style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
//                       ),
//                       Text('ID: ${_selectedPatient!.patientId}'),
//                     ],
//                   ),
//                 ),
//                 IconButton(
//                   icon: const Icon(Icons.clear),
//                   onPressed: () {
//                     setState(() {
//                       _selectedPatient = null;
//                       _searchController.clear();
//                     });
//                   },
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ],
//     );
//   }

//   Widget _buildDoctorsGrid() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'select_doctor'.tr(),
//           style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
//         ),
//         const SizedBox(height: 8),
//         Wrap(
//           spacing: 12,
//           runSpacing: 12,
//           children: widget.availableDoctors.map((doctor) {
//             final isSelected = _selectedDoctor?.id == doctor.id;
//             return FilterChip(
//               label: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     doctor.name,
//                     style: AppTextStyles.body.copyWith(
//                       fontWeight: FontWeight.bold,
//                       color: isSelected ? AppColors.white : AppColors.grey800,
//                     ),
//                   ),
//                   Text(
//                     doctor.specialization,
//                     style: AppTextStyles.caption.copyWith(
//                       color: isSelected ? AppColors.white : AppColors.grey600,
//                     ),
//                   ),
//                 ],
//               ),
//               selected: isSelected,
//               onSelected: (selected) {
//                 setState(() {
//                   _selectedDoctor = selected ? doctor : null;
//                 });
//               },
//               backgroundColor: AppColors.grey100,
//               selectedColor: AppColors.primary,
//               checkmarkColor: AppColors.white,
//             );
//           }).toList(),
//         ),
//       ],
//     );
//   }

//   Widget _buildAppointmentType() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'appointment_type'.tr(),
//           style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
//         ),
//         const SizedBox(height: 8),
//         DropdownButtonFormField<String>(
//           initialValue: _selectedType,
//           items: [
//             'consultation',
//             'checkup',
//             'follow_up',
//             'emergency',
//           ].map((type) {
//             return DropdownMenuItem(
//               value: type,
//               child: Text(type.tr()),
//             );
//           }).toList(),
//           onChanged: (value) {
//             setState(() {
//               _selectedType = value!;
//             });
//           },
//           decoration: InputDecoration(
//             border: OutlineInputBorder(
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildEmergencyToggle() {
//     return Row(
//       children: [
//         Checkbox(
//           value: _isEmergency,
//           onChanged: (value) {
//             setState(() {
//               _isEmergency = value ?? false;
//             });
//           },
//         ),
//         Text(
//           'emergency_appointment'.tr(),
//           style: AppTextStyles.body,
//         ),
//       ],
//     );
//   }

//   Widget _buildNotesField() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'notes'.tr(),
//           style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
//         ),
//         const SizedBox(height: 8),
//         TextFormField(
//           controller: _notesController,
//           maxLines: 3,
//           decoration: InputDecoration(
//             hintText: 'additional_notes'.tr(),
//             border: OutlineInputBorder(
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildActionButtons() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.end,
//       children: [
//         TextButton(
//           onPressed: () => Navigator.of(context).pop(),
//           child: Text('cancel'.tr()),
//         ),
//         const SizedBox(width: 12),
//         FilledButton(
//           onPressed: _submitForm,
//           child: Text(widget.appointment == null ? 'book_appointment'.tr() : 'update_appointment'.tr()),
//         ),
//       ],
//     );
//   }
// }