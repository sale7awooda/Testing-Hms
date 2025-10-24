import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';
import 'package:hospital_management_client/shared/widgets/appointments/appointment_booking_dialog.dart';
import '../../../app/theme.dart';
import '../../../core/models/patients_model.dart';
// import '../../../core/providers/appointment_provider.dart';

class PatientActionsCard extends ConsumerStatefulWidget {
  final Patient selectedPatient;
  final VoidCallback onClearSelection;

  const PatientActionsCard({
    super.key,
    required this.selectedPatient,
    required this.onClearSelection,
  });

  @override
  ConsumerState<PatientActionsCard> createState() => _PatientActionsCardState();
}

class _PatientActionsCardState extends ConsumerState<PatientActionsCard> {
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(color: AppColors.primary.withValues(alpha: .2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: .1),
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.selectedPatient.fullName,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'ID: ${widget.selectedPatient.patientId} • ${widget.selectedPatient.age} years • ${widget.selectedPatient.gender.tr()}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.clear, color: AppColors.error),
                  onPressed: widget.onClearSelection,
                  tooltip: 'clear_selection'.tr(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'actions_available'.tr(),
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildActionChip(
                  icon: Icons.calendar_today,
                  label: 'schedule_appointment'.tr(),
                  onTap: () => _showAppointmentDialog('consultation'),
                ),
                _buildActionChip(
                  icon: Icons.medical_services,
                  label: 'nurse_consultation'.tr(),
                  onTap: () => _showAppointmentDialog('nurse_consultation'),
                ),
                _buildActionChip(
                  icon: Icons.emergency,
                  label: 'emergency'.tr(),
                  onTap: () => _showEmergencyDialog(),
                  isEmergency: true,
                ),
                _buildActionChip(
                  icon: Icons.hotel,
                  label: 'admit_to_room'.tr(),
                  onTap: _showAdmissionDialog,
                ),
                _buildActionChip(
                  icon: Icons.medical_services,
                  label: 'book_operation'.tr(),
                  onTap: _showOperationDialog,
                ),
                _buildActionChip(
                  icon: Icons.science,
                  label: 'lab_tests'.tr(),
                  onTap: _showLabTestsDialog,
                ),
                _buildActionChip(
                  icon: Icons.history,
                  label: 'view_history'.tr(),
                  onTap: _showPatientHistory,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isEmergency = false,
  }) {
    return ActionChip(
      side: BorderSide(color: AppColors.grey100),
      avatar: Icon(
        icon,
        size: 20,
        color: isEmergency ? AppColors.error : AppColors.primary,
      ),
      label: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color: isEmergency ? AppColors.error : AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: isEmergency
          ? AppColors.error.withValues(alpha: .1)
          : AppColors.primary.withValues(alpha: .1),
      onPressed: onTap,
    );
  }

  void _showAppointmentDialog(String type) {
    SmartDialog.show(
      builder: (context) => AppointmentFormDialog(
        patient: widget.selectedPatient,
        appointmentType: type,
      ),
    );
  }

  void _showEmergencyDialog() {
    SmartDialog.show(
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.emergency, color: AppColors.error),
            const SizedBox(width: 8),
            Text('emergency_appointment'.tr()),
          ],
        ),
        content: Text('create_emergency_appointment_for'
            .tr(args: [widget.selectedPatient.fullName])),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              SmartDialog.dismiss();
              _createEmergencyAppointment();
            },
            child: Text('create_emergency'.tr()),
          ),
        ],
      ),
    );
  }

  void _createEmergencyAppointment() async {
    try {
      // Find emergency doctor
      final medicalStaff =
          await ref.read(appointmentProvider.notifier).loadAvailableDoctors(
                // staffType: 'doctor',
                date: DateTime.now().toIso8601String().split('T')[0],
              );

      final emergencyDoctor = medicalStaff.firstWhere(
        (staff) =>
            staff.specialization?.toLowerCase().contains('emergency') == true,
        orElse: () => medicalStaff.first,
      );

      final result =
          await ref.read(appointmentProvider.notifier).createAppointment({
        'patient_id': widget.selectedPatient.id,
        'doctor_id': emergencyDoctor.id,
        'appointment_date': DateTime.now().toIso8601String().split('T')[0],
        'appointment_time': TimeOfDay.now().format(context),
        'type': 'emergency',
        'reason': 'Emergency consultation',
        'is_emergency': true,
      });

      if (result.isSuccess) {
        SmartDialog.showToast('Emergency appointment created successfully');
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.showToast('Error creating emergency appointment');
    }
  }

  void _showAdmissionDialog() {
    SmartDialog.showToast('Admission feature coming soon');
  }

  void _showOperationDialog() {
    SmartDialog.showToast('Operation booking feature coming soon');
  }

  void _showLabTestsDialog() {
    SmartDialog.showToast('Lab tests feature coming soon');
  }

  void _showPatientHistory() async {
    SmartDialog.showLoading(msg: 'loading_history'.tr());

    try {
      // final history = await ref
      //     .read(appointmentProvider.notifier)
      //     .loadPatientHistory(widget.selectedPatient.id);

      // SmartDialog.dismiss();

      // SmartDialog.show(
      //   builder: (context) => AlertDialog(
      //     title: Text('patient_history'.tr()),
      //     content: SizedBox(
      //       width: 600,
      //       height: 400,
      //       child: history.isEmpty
      //           ? Center(child: Text('no_history_found'.tr()))
      //           : ListView.builder(
      //               itemCount: history.length,
      //               itemBuilder: (context, index) {
      //                 final item = history[index];
      //                 return ListTile(
      //                   leading: _getServiceIcon(item.serviceType),
      //                   title: Text(item.description),
      //                   subtitle: Text(
      //                       '${_formatDate(item.serviceDate)} • ${item.status.tr()}'),
      //                   trailing: Text(item.serviceType.tr()),
      //                 );
      //               },
      //             ),
      //     ),
      //     actions: [
      //       TextButton(
      //         onPressed: () => SmartDialog.dismiss(),
      //         child: Text('close'.tr()),
      //       ),
      //     ],
      //   ),
      // );
    
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('Error loading patient history');
    }
  }

  Icon _getServiceIcon(String serviceType) {
    switch (serviceType) {
      case 'appointment':
        return const Icon(Icons.calendar_today);
      case 'admission':
        return const Icon(Icons.hotel);
      case 'operation':
        return const Icon(Icons.medical_services);
      case 'lab_test':
        return const Icon(Icons.science);
      case 'emergency':
        return const Icon(Icons.emergency);
      default:
        return const Icon(Icons.medical_services);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
