// lib/features/appointments/presentation/widgets/appointment_filters_header.dart - REFACTORED
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';

class AppointmentFiltersHeader extends ConsumerStatefulWidget {
  final VoidCallback onFiltersChanged;

  const AppointmentFiltersHeader({super.key, required this.onFiltersChanged});

  @override
  ConsumerState<AppointmentFiltersHeader> createState() => _AppointmentFiltersHeaderState();
}

class _AppointmentFiltersHeaderState extends ConsumerState<AppointmentFiltersHeader> {
  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(appointmentProvider.select((state) => state.filters));
    final doctorsAsync = ref.watch(availableDoctorsProvider(null));

    return Row(
      children: [
        // Status filter
        _buildStatusFilter(filters.status),
        const SizedBox(width: 12),
        
        // Doctor filter
        _buildDoctorFilter(doctorsAsync, filters.doctorId),
        const SizedBox(width: 12),
        
        // Date filter
        _buildDateFilter(filters.date),
        const SizedBox(width: 12),
        
        // Payment status filter
        _buildPaymentStatusFilter(filters.paymentStatus),
        const SizedBox(width: 12),
        
        // Reset filters button
        if (filters.hasActiveFilters)
          OutlinedButton(
            onPressed: _resetFilters,
            child: Text('reset_filters'.tr()),
          ),
      ],
    );
  }

  Widget _buildStatusFilter(String currentStatus) {
    final statusOptions = [
      {'value': '', 'label': 'all_statuses'},
      {'value': 'pending_payment', 'label': 'pending_payment'},
      {'value': 'confirmed', 'label': 'confirmed'},
      {'value': 'scheduled', 'label': 'scheduled'},
      {'value': 'completed', 'label': 'completed'},
      {'value': 'cancelled', 'label': 'cancelled'},
      {'value': 'refunded', 'label': 'refunded'},
    ];

    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentStatus.isEmpty ? null : currentStatus,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_statuses'.tr()),
          ),
          items: statusOptions.map((status) {
            return DropdownMenuItem(
              value: status['value']!.isEmpty ? null : status['value'],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(status['label']!.tr()),
              ),
            );
          }).toList(),
          onChanged: (newStatus) => _updateStatusFilter(newStatus),
        ),
      ),
    );
  }

  Widget _buildDoctorFilter(AsyncValue<List<MedicalStaff>> doctorsAsync, int? currentDoctorId) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: doctorsAsync.when(
        data: (doctors) => DropdownButtonHideUnderline(
          child: DropdownButton<int?>(
            value: currentDoctorId,
            isExpanded: true,
            hint: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('all_doctors'.tr()),
            ),
            items: [
              DropdownMenuItem(
                value: null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('all_doctors'.tr()),
                ),
              ),
              ...doctors.map((doctor) {
                return DropdownMenuItem(
                  value: int.parse(doctor.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(doctor.name),
                        if (doctor.specialization != null && doctor.specialization!.isNotEmpty)
                          Text(
                            doctor.specialization!,
                            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            onChanged: (doctorId) => _updateDoctorFilter(doctorId),
          ),
        ),
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (error, stack) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('error_loading_doctors'.tr(), style: AppTextStyles.caption),
        ),
      ),
    );
  }

  Widget _buildPaymentStatusFilter(String currentPaymentStatus) {
    final paymentOptions = [
      {'value': '', 'label': 'all_payments'},
      {'value': 'pending', 'label': 'pending'},
      {'value': 'paid', 'label': 'paid'},
      {'value': 'refunded', 'label': 'refunded'},
    ];

    return Container(
      width: 160,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentPaymentStatus.isEmpty ? null : currentPaymentStatus,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_payments'.tr()),
          ),
          items: paymentOptions.map((status) {
            return DropdownMenuItem(
              value: status['value']!.isEmpty ? null : status['value'],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(status['label']!.tr()),
              ),
            );
          }).toList(),
          onChanged: (newStatus) => _updatePaymentStatusFilter(newStatus),
        ),
      ),
    );
  }

  Widget _buildDateFilter(String currentDate) {
    return Container(
      width: 150,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'select_date'.tr(),
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.calendar_today, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onTap: () => _selectDate(),
        controller: TextEditingController(
          text: currentDate.isEmpty 
              ? '' 
              : _formatDisplayDate(currentDate),
        ),
        readOnly: true,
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
      doctorId: currentFilters.doctorId,
      paymentStatus: currentFilters.paymentStatus,
    );
  }

  void _updateDoctorFilter(int? doctorId) {
    final currentFilters = ref.read(appointmentProvider).filters;
    ref.read(appointmentProvider.notifier).loadAppointments(
      status: currentFilters.status,
      date: currentFilters.date,
      doctorId: doctorId,
      paymentStatus: currentFilters.paymentStatus,
    );
  }

  void _updatePaymentStatusFilter(String? paymentStatus) {
    final currentFilters = ref.read(appointmentProvider).filters;
    ref.read(appointmentProvider.notifier).loadAppointments(
      status: currentFilters.status,
      date: currentFilters.date,
      doctorId: currentFilters.doctorId,
      paymentStatus: paymentStatus ?? '',
    );
  }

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
    );

    if (picked != null) {
      final selectedDate = picked.toIso8601String().split('T')[0];
      ref.read(appointmentProvider.notifier).loadAppointments(
        status: currentFilters.status,
        date: selectedDate,
        doctorId: currentFilters.doctorId,
        paymentStatus: currentFilters.paymentStatus,
      );
    }
  }

  void _resetFilters() {
    ref.read(appointmentProvider.notifier).resetFilters();
  }
}