import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';

class AppointmentFiltersHeader extends ConsumerStatefulWidget {
  final VoidCallback onFiltersChanged;

  const AppointmentFiltersHeader({super.key, required this.onFiltersChanged});

  @override
  ConsumerState<AppointmentFiltersHeader> createState() => _AppointmentFiltersHeaderState();
}

class _AppointmentFiltersHeaderState extends ConsumerState<AppointmentFiltersHeader> {
  
  @override
  void initState() {
    super.initState();
    // Load medical staff when the filter header is initialized
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _loadMedicalStaff();
    // });
  }

  // void _loadMedicalStaff() {
  //   ref.read(medicalStaffProvider.notifier).loadMedicalStaff();
  // }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(appointmentProvider.select((state) => state.filters));
    // final medicalStaffState = ref.watch(medicalStaffProvider);

    return Row(
      children: [
        // Status filter
        _buildStatusFilter(filters.status),
        const SizedBox(width: 12),
        
        // Medical Staff filter
        // _buildMedicalStaffFilter(medicalStaffState, filters.medicalStaffId),
        const SizedBox(width: 12),
        
        // Date filter
        _buildDateFilter(filters.date),
        const SizedBox(width: 12),
        
        // Reset filters button
        if (filters.hasActiveFilters)
          OutlinedButton(
            onPressed: _resetFilters,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.primary),
            ),
            child: Text(
              'reset_filters'.tr(),
              style: TextStyle(color: AppColors.primary),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusFilter(String currentStatus) {
    final statusOptions = [
      {'value': '', 'label': 'all_statuses'},
      {'value': 'pending', 'label': 'pending'},
      {'value': 'scheduled', 'label': 'scheduled'},
      {'value': 'cancelled', 'label': 'cancelled'},
      {'value': 'refunded', 'label': 'refunded'},
    ];

    return Container(
      width: 180,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey400),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentStatus.isEmpty ? null : currentStatus,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'all_statuses'.tr(),
              style: AppTextStyles.body.copyWith(color: AppColors.grey600),
            ),
          ),
          items: statusOptions.map((status) {
            return DropdownMenuItem(
              value: status['value']!.isEmpty ? null : status['value'],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  status['label']!.tr(),
                  style: AppTextStyles.body,
                ),
              ),
            );
          }).toList(),
          onChanged: (newStatus) => _updateStatusFilter(newStatus),
          style: AppTextStyles.body,
        ),
      ),
    );
  }

  // Widget _buildMedicalStaffFilter(MedicalStaffState medicalStaffState, String? currentStaffId) {
  //   final staffList = medicalStaffState.medicalStaff;

  //   // If there's an error loading staff, show error state
  //   if (medicalStaffState.error.isNotEmpty) {
  //     return Container(
  //       width: 220,
  //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  //       decoration: BoxDecoration(
  //         color: AppColors.white,
  //         borderRadius: AppBorderRadius.borderRadiusMD,
  //         border: Border.all(color: AppColors.error),
  //       ),
  //       child: Row(
  //         children: [
  //           Icon(Icons.error_outline, size: 16, color: AppColors.error),
  //           const SizedBox(width: 8),
  //           Expanded(
  //             child: Text(
  //               'failed_to_load_staff'.tr(),
  //               style: AppTextStyles.caption.copyWith(color: AppColors.error),
  //               maxLines: 1,
  //               overflow: TextOverflow.ellipsis,
  //             ),
  //           ),
  //           IconButton(
  //             icon: Icon(Icons.refresh, size: 16, color: AppColors.primary),
  //             onPressed: _loadMedicalStaff,
  //             padding: EdgeInsets.zero,
  //             constraints: const BoxConstraints(minWidth: 24),
  //           ),
  //         ],
  //       ),
  //     );
  //   }

  //   return Container(
  //     width: 220,
  //     decoration: BoxDecoration(
  //       color: AppColors.white,
  //       borderRadius: AppBorderRadius.borderRadiusMD,
  //       border: Border.all(color: AppColors.grey400),
  //     ),
  //     child: medicalStaffState.isLoading
  //         ? const Padding(
  //             padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  //             child: SizedBox(
  //               height: 20,
  //               width: 20,
  //               child: CircularProgressIndicator(strokeWidth: 2),
  //             ),
  //           )
  //         : DropdownButtonHideUnderline(
  //             child: DropdownButton<String?>(
  //               value: currentStaffId,
  //               isExpanded: true,
  //               hint: Padding(
  //                 padding: const EdgeInsets.symmetric(horizontal: 12),
  //                 child: Text(
  //                   'all_staff'.tr(),
  //                   style: AppTextStyles.body.copyWith(color: AppColors.grey600),
  //                 ),
  //               ),
  //               items: [
  //                 DropdownMenuItem(
  //                   value: null,
  //                   child: Padding(
  //                     padding: const EdgeInsets.symmetric(horizontal: 12),
  //                     child: Text(
  //                       'all_staff'.tr(),
  //                       style: AppTextStyles.body,
  //                     ),
  //                   ),
  //                 ),
  //                 ...staffList.map((staff) {
  //                   return DropdownMenuItem(
  //                     value: staff.id,
  //                     child: Padding(
  //                       padding: const EdgeInsets.symmetric(horizontal: 12),
  //                       child: Column(
  //                         crossAxisAlignment: CrossAxisAlignment.start,
  //                         mainAxisSize: MainAxisSize.min,
  //                         children: [
  //                           Text(
  //                             staff.fullName,
  //                             style: AppTextStyles.body,
  //                             maxLines: 1,
  //                             overflow: TextOverflow.ellipsis,
  //                           ),
  //                           if (staff.specialization != null && staff.specialization!.isNotEmpty)
  //                             Text(
  //                               staff.specialization!,
  //                               style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
  //                               maxLines: 1,
  //                               overflow: TextOverflow.ellipsis,
  //                             ),
  //                         ],
  //                       ),
  //                     ),
  //                   );
  //                 }),
  //               ],
  //               onChanged: (staffId) => _updateMedicalStaffFilter(staffId),
  //               style: AppTextStyles.body,
  //             ),
  //           ),
  //   );
  // }

  Widget _buildDateFilter(String currentDate) {
    return Container(
      width: 150,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey400),
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'select_date'.tr(),
          hintStyle: AppTextStyles.body.copyWith(color: AppColors.grey600),
          border: InputBorder.none,
          prefixIcon: Icon(Icons.calendar_today, size: 20, color: AppColors.grey600),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          isDense: true,
        ),
        onTap: () => _selectDate(),
        controller: TextEditingController(
          text: currentDate.isEmpty 
              ? '' 
              : _formatDisplayDate(currentDate),
        ),
        readOnly: true,
        style: AppTextStyles.body,
      ),
    );
  }

  String _formatDisplayDate(String date) {
    try {
      final parts = date.split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}/${parts[0]}';
      }
      return date;
    } catch (e) {
      return date;
    }
  }

  void _updateStatusFilter(String? status) {
    final currentFilters = ref.read(appointmentProvider).filters;
    ref.read(appointmentProvider.notifier).loadAppointments(
      status: status ?? '',
      date: currentFilters.date,
      medicalStaffId: currentFilters.medicalStaffId,
    );
    widget.onFiltersChanged();
  }

  // void _updateMedicalStaffFilter(String? staffId) {
  //   final currentFilters = ref.read(appointmentProvider).filters;
  //   ref.read(appointmentProvider.notifier).loadAppointments(
  //     status: currentFilters.status,
  //     date: currentFilters.date,
  //     medicalStaffId: staffId,
  //   );
  //   widget.onFiltersChanged();
  // }

  Future<void> _selectDate() async {
    final currentFilters = ref.read(appointmentProvider).filters;
    final initialDate = currentFilters.date.isEmpty 
        ? DateTime.now() 
        : DateTime.parse(currentFilters.date);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.white,
              onSurface: AppColors.grey800,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final selectedDate = picked.toIso8601String().split('T')[0];
      ref.read(appointmentProvider.notifier).loadAppointments(
        status: currentFilters.status,
        date: selectedDate,
        medicalStaffId: currentFilters.medicalStaffId,
      );
      widget.onFiltersChanged();
    }
  }

  void _resetFilters() {
    ref.read(appointmentProvider.notifier).resetFilters();
    widget.onFiltersChanged();
  }
}