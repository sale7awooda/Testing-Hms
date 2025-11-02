// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:hospital_management_client/app/theme.dart';
// import 'package:hospital_management_client/core/providers/appointment_provider.dart';

// class AppointmentFiltersHeader extends ConsumerStatefulWidget {
//   final VoidCallback onFiltersChanged;

//   const AppointmentFiltersHeader({super.key, required this.onFiltersChanged});

//   @override
//   ConsumerState<AppointmentFiltersHeader> createState() => _AppointmentFiltersHeaderState();
// }

// class _AppointmentFiltersHeaderState extends ConsumerState<AppointmentFiltersHeader> {
  
//   @override
//   Widget build(BuildContext context) {
//     final filters = ref.watch(appointmentProvider.select((state) => state.filters));

//     return Row(
//       children: [
//         // Status filter
//         _buildStatusFilter(filters.status),
//         const SizedBox(width: 12),
        
//         // Bill status filter
//         _buildBillFilter(filters.hasBill),
//         const SizedBox(width: 12),
        
//         // Date filter
//         _buildDateFilter(filters.date),
//         const SizedBox(width: 12),
        
//         // Reset filters button
//         if (filters.hasActiveFilters)
//           OutlinedButton(
//             onPressed: _resetFilters,
//             style: OutlinedButton.styleFrom(
//               side: BorderSide(color: AppColors.primary),
//             ),
//             child: Text(
//               'reset_filters'.tr(),
//               style: TextStyle(color: AppColors.primary),
//             ),
//           ),
//       ],
//     );
//   }

//   Widget _buildStatusFilter(String currentStatus) {
//     final statusOptions = [
//       {'value': '', 'label': 'all_statuses'},
//       {'value': 'pending', 'label': 'pending'},
//       {'value': 'scheduled', 'label': 'scheduled'},
//       {'value': 'cancelled', 'label': 'cancelled'},
//       {'value': 'completed', 'label': 'completed'}, // UPDATED: removed refunded
//     ];

//     return Container(
//       width: 180,
//       decoration: BoxDecoration(
//         color: AppColors.white,
//         borderRadius: AppBorderRadius.borderRadiusMD,
//         border: Border.all(color: AppColors.grey400),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<String>(
//           value: currentStatus.isEmpty ? null : currentStatus,
//           isExpanded: true,
//           hint: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 12),
//             child: Text(
//               'all_statuses'.tr(),
//               style: AppTextStyles.body.copyWith(color: AppColors.grey600),
//             ),
//           ),
//           items: statusOptions.map((status) {
//             return DropdownMenuItem(
//               value: status['value']!.isEmpty ? null : status['value'],
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 12),
//                 child: Text(
//                   status['label']!.tr(),
//                   style: AppTextStyles.body,
//                 ),
//               ),
//             );
//           }).toList(),
//           onChanged: (newStatus) => _updateStatusFilter(newStatus),
//           style: AppTextStyles.body,
//         ),
//       ),
//     );
//   }

//   Widget _buildBillFilter(bool? currentBillStatus) {
//     final billOptions = [
//       {'value': null, 'label': 'all_bills'},
//       {'value': true, 'label': 'has_bill'},
//       {'value': false, 'label': 'no_bill'},
//     ];

//     return Container(
//       width: 140,
//       decoration: BoxDecoration(
//         color: AppColors.white,
//         borderRadius: AppBorderRadius.borderRadiusMD,
//         border: Border.all(color: AppColors.grey400),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<bool?>(
//           value: currentBillStatus,
//           isExpanded: true,
//           hint: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 12),
//             child: Text(
//               'all_bills'.tr(),
//               style: AppTextStyles.body.copyWith(color: AppColors.grey600),
//             ),
//           ),
//           items: billOptions.map((option) {
//             return DropdownMenuItem<bool?>(
//               value: option['value']as bool?,
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 12),
//                 child: Text(
//                   option['label']!.toString().tr(),
//                   style: AppTextStyles.body,
//                 ),
//               ),
//             );
//           }).toList(),
//           onChanged: (newBillStatus) => _updateBillFilter(newBillStatus),
//           style: AppTextStyles.body,
//         ),
//       ),
//     );
//   }

//   Widget _buildDateFilter(String currentDate) {
//     return Container(
//       width: 150,
//       decoration: BoxDecoration(
//         color: AppColors.white,
//         borderRadius: AppBorderRadius.borderRadiusMD,
//         border: Border.all(color: AppColors.grey400),
//       ),
//       child: TextField(
//         decoration: InputDecoration(
//           hintText: 'select_date'.tr(),
//           hintStyle: AppTextStyles.body.copyWith(color: AppColors.grey600),
//           border: InputBorder.none,
//           prefixIcon: Icon(Icons.calendar_today, size: 20, color: AppColors.grey600),
//           contentPadding: const EdgeInsets.symmetric(horizontal: 12),
//           isDense: true,
//         ),
//         onTap: () => _selectDate(),
//         controller: TextEditingController(
//           text: currentDate.isEmpty 
//               ? '' 
//               : _formatDisplayDate(currentDate),
//         ),
//         readOnly: true,
//         style: AppTextStyles.body,
//       ),
//     );
//   }

//   String _formatDisplayDate(String date) {
//     try {
//       final parts = date.split('-');
//       if (parts.length == 3) {
//         return '${parts[2]}/${parts[1]}/${parts[0]}';
//       }
//       return date;
//     } catch (e) {
//       return date;
//     }
//   }

//   void _updateStatusFilter(String? status) {
//     final currentFilters = ref.read(appointmentProvider).filters;
//     ref.read(appointmentProvider.notifier).loadAppointments(
//       status: status ?? '',
//       date: currentFilters.date,
//       medicalStaffId: currentFilters.medicalStaffId,
//       hasBill: currentFilters.hasBill,
//     );
//     widget.onFiltersChanged();
//   }

//   void _updateBillFilter(bool? hasBill) {
//     final currentFilters = ref.read(appointmentProvider).filters;
//     ref.read(appointmentProvider.notifier).loadAppointments(
//       status: currentFilters.status,
//       date: currentFilters.date,
//       medicalStaffId: currentFilters.medicalStaffId,
//       hasBill: hasBill,
//     );
//     widget.onFiltersChanged();
//   }

//   Future<void> _selectDate() async {
//     final currentFilters = ref.read(appointmentProvider).filters;
//     final initialDate = currentFilters.date.isEmpty 
//         ? DateTime.now() 
//         : DateTime.parse(currentFilters.date);

//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: initialDate,
//       firstDate: DateTime.now().subtract(const Duration(days: 365)),
//       lastDate: DateTime.now().add(const Duration(days: 365)),
//       builder: (context, child) {
//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: ColorScheme.light(
//               primary: AppColors.primary,
//               onPrimary: AppColors.white,
//               onSurface: AppColors.grey800,
//             ),
//             textButtonTheme: TextButtonThemeData(
//               style: TextButton.styleFrom(
//                 foregroundColor: AppColors.primary,
//               ),
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );

//     if (picked != null) {
//       final selectedDate = picked.toIso8601String().split('T')[0];
//       ref.read(appointmentProvider.notifier).loadAppointments(
//         status: currentFilters.status,
//         date: selectedDate,
//         medicalStaffId: currentFilters.medicalStaffId,
//         hasBill: currentFilters.hasBill,
//       );
//       widget.onFiltersChanged();
//     }
//   }

//   void _resetFilters() {
//     ref.read(appointmentProvider.notifier).resetFilters();
//     widget.onFiltersChanged();
//   }
// }