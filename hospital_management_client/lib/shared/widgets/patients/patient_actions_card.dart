import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';
import 'package:hospital_management_client/shared/widgets/appointments/appointment_booking_dialog.dart';
import '../../../app/theme.dart';
import '../../../core/models/patients_model.dart';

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
      margin: const EdgeInsets.only(left: 8,right: 8,bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(color: AppColors.primary.withValues(alpha: .2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient Info Header
            _buildPatientInfoHeader(),
            const SizedBox(height: 10),

            // Divider
            Divider(
              color: AppColors.grey400,
              height: 1,
            ),
            const SizedBox(height: 10),

            // Actions Section
            _buildActionsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientInfoHeader() {
    return Row(
      children: [
        // Patient Avatar
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: .1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.person, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),

        // Patient Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.selectedPatient.fullName,
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.grey800,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _buildInfoChip(
                    'ID: ${widget.selectedPatient.patientId}',
                    Icons.badge,
                  ),
                  _buildInfoChip(
                    '${widget.selectedPatient.age} ${'years'.tr()}',
                    Icons.cake,
                  ),
                  _buildInfoChip(
                    widget.selectedPatient.gender.tr(),
                    Icons.person_outline,
                  ),
                  if (widget.selectedPatient.phone.isNotEmpty)
                    _buildInfoChip(
                      widget.selectedPatient.phone,
                      Icons.phone,
                    ),
                ],
              ),
            ],
          ),
        ),

        // Clear Selection Button
        Tooltip(
          message: 'clear_selection_description'.tr(),
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: AppBorderRadius.borderRadiusMD,
              ),
              child: Icon(Icons.clear, size: 18, color: AppColors.error),
            ),
            onPressed: widget.onClearSelection,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.grey600),
          const SizedBox(width: 4),
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        // Padding(
        //   padding: const EdgeInsets.only(bottom: 12),
        //   child: Row(
        //     children: [
        //       Icon(Icons.medical_services, size: 18, color: AppColors.primary),
        //       const SizedBox(width: 8),
        //       Text(
        //         'medical_services'.tr(),
        //         style: AppTextStyles.body.copyWith(
        //           fontWeight: FontWeight.w600,
        //           color: AppColors.grey800,
        //         ),
        //       ),
        //     ],
        //   ),
        // ),

        // Action Chips Grid
        Center(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              _buildActionChip(
                icon: Icons.calendar_today,
                label: 'schedule_appointment'.tr(),
                description: 'schedule_appointment_description'.tr(),
                onTap: () => _showAppointmentDialog('consultation'),
                // color: AppColors.info,
              ),
              _buildActionChip(
                icon: Icons.local_hospital,
                label: 'nurse_service'.tr(),
                description: 'nurse_service_description'.tr(),
                onTap: () => _showAppointmentDialog('nurse_service'),
                // color: AppColors.warning,
              ),
              _buildActionChip(
                icon: Icons.emergency,
                label: 'emergency'.tr(),
                description: 'emergency_description'.tr(),
                onTap: () => _showAppointmentDialog('emergency'),
                color: AppColors.error,
                isEmergency: true,
              ),
              _buildActionChip(
                icon: Icons.king_bed,
                label: 'room_admission'.tr(),
                description: 'room_admission_description'.tr(),
                onTap: _showRoomAdmissionToast,
                // color: AppColors.success,
              ),
              _buildActionChip(
                icon: Icons.medical_services,
                label: 'operation'.tr(),
                description: 'operation_description'.tr(),
                onTap: _showOperationBookingToast,
                // color: AppColors.primaryDark,
              ),
              _buildActionChip(
                icon: Icons.science,
                label: 'lab_test'.tr(),
                description: 'lab_test_description'.tr(),
                onTap: _showLabTestToast,
                // color: AppColors.info,
              ),
              _buildActionChip(
                icon: Icons.history,
                label: 'view_history'.tr(),
                description: 'view_history_description'.tr(),
                onTap: _showPatientHistory,
                // color: AppColors.grey600,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required String description,
    required VoidCallback onTap,
    Color? color,
    bool isEmergency = false,
  }) {
    return ActionChip(
      tooltip: description,
      side: BorderSide(
        color:color?.withValues(alpha: .3)?? AppColors.primary.withValues(alpha: .3),
        width: 1.5,
      ),
      avatar: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color:color?.withValues(alpha: .1)?? AppColors.primary.withValues(alpha: .1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 16,
          color:color?? AppColors.primary,
        ),
      ),
      label: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color:color?? AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: AppColors.primary.withValues(alpha: .05),
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: .1),
      onPressed: onTap,
    );
  }

  void _showAppointmentDialog(String type) {
    showDialog(
      context: context,
      builder: (context) => AppointmentFormDialog(
        patient: widget.selectedPatient,
        appointmentType: type,
      ),
    );
  }

  void _showRoomAdmissionToast() {
    SmartDialog.show(
      builder: (context) => _buildFeatureComingSoonDialog(
        title: 'room_admission'.tr(),
        description: 'room_admission_coming_soon'.tr(),
        icon: Icons.king_bed,
        color: AppColors.success,
      ),
    );
  }

  void _showOperationBookingToast() {
    SmartDialog.show(
      builder: (context) => _buildFeatureComingSoonDialog(
        title: 'operation_booking'.tr(),
        description: 'operation_booking_coming_soon'.tr(),
        icon: Icons.medical_services,
        color: AppColors.primaryDark,
      ),
    );
  }

  void _showLabTestToast() {
    SmartDialog.show(
      builder: (context) => _buildFeatureComingSoonDialog(
        title: 'lab_tests'.tr(),
        description: 'lab_tests_coming_soon'.tr(),
        icon: Icons.science,
        color: AppColors.info,
      ),
    );
  }

  Widget _buildFeatureComingSoonDialog({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTextStyles.heading3.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.grey800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => SmartDialog.dismiss(),
              style: FilledButton.styleFrom(
                backgroundColor: color,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppBorderRadius.borderRadiusMD,
                ),
              ),
              child: Text('understand'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientHistory() async {
    SmartDialog.showLoading(msg: 'loading_patient_history'.tr());

    try {
      final history = await ref
          .read(appointmentProvider.notifier)
          .loadPatientHistory(widget.selectedPatient.id.toString());

      SmartDialog.dismiss();

      SmartDialog.show(
        builder: (context) => _buildPatientHistoryDialog(history),
      );
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('error_loading_patient_history'.tr());
    }
  }

  Widget _buildPatientHistoryDialog(List<dynamic> history) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      child: Container(
        width: 700,
        constraints: const BoxConstraints(maxHeight: 600),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .1),
                    borderRadius: AppBorderRadius.borderRadiusLG,
                  ),
                  child:
                      Icon(Icons.history, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'patient_medical_history'.tr(),
                    style: AppTextStyles.heading2.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.grey200,
                      borderRadius: AppBorderRadius.borderRadiusMD,
                    ),
                    child: const Icon(Icons.close, size: 20),
                  ),
                  onPressed: () => SmartDialog.dismiss(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Patient Info
            Card(
              color: AppColors.grey50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: .1),
                      child: Icon(Icons.person,
                          color: AppColors.primary, size: 20),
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
                            'ID: ${widget.selectedPatient.patientId} • ${'age'.tr()}: ${widget.selectedPatient.age} • ${'gender'.tr()}: ${widget.selectedPatient.gender.tr()}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // History List
            Expanded(
              child: history.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_toggle_off,
                              size: 64, color: AppColors.grey400),
                          const SizedBox(height: 16),
                          Text(
                            'no_medical_history'.tr(),
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.grey600,
                            ),
                          ),
                          Text(
                            'no_medical_history_description'.tr(),
                            style: AppTextStyles.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: history.length,
                      separatorBuilder: (context, index) =>
                          Divider(color: AppColors.grey200, height: 1),
                      itemBuilder: (context, index) {
                        final item = history[index];
                        return _buildHistoryItem(item);
                      },
                    ),
            ),

            // Close Button
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () => SmartDialog.dismiss(),
                child: Text('close'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(dynamic item) {
    final icon = _getServiceIcon(item.serviceType);
    final statusColor = _getStatusColor(item.status);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: icon.color?.withValues(alpha: .1),
          shape: BoxShape.circle,
        ),
        child: icon,
      ),
      title: Text(
        item.description ?? 'no_description'.tr(),
        style: AppTextStyles.body.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            '${_formatDate(item.serviceDate)} • ${item.serviceType.toString().tr()}',
            style: AppTextStyles.caption,
          ),
        ],
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: .1),
          borderRadius: AppBorderRadius.borderRadiusMD,
          border: Border.all(color: statusColor.withValues(alpha: .3)),
        ),
        child: Text(
          item.status.toString().tr(),
          style: AppTextStyles.caption.copyWith(
            color: statusColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Icon _getServiceIcon(String serviceType) {
    switch (serviceType.toLowerCase()) {
      case 'appointment':
        return Icon(Icons.calendar_today, color: AppColors.primary);
      case 'consultation':
        return Icon(Icons.medical_services, color: AppColors.primary);
      case 'nurse_service':
        return Icon(Icons.local_hospital, color: AppColors.warning);
      case 'emergency':
        return Icon(Icons.emergency, color: AppColors.error);
      case 'operation':
        return Icon(Icons.medical_services, color: AppColors.info);
      case 'lab_test':
        return Icon(Icons.science, color: AppColors.success);
      default:
        return Icon(Icons.medical_services, color: AppColors.grey600);
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
        return AppColors.success;
      case 'pending':
      case 'scheduled':
        return AppColors.warning;
      case 'cancelled':
      case 'failed':
        return AppColors.error;
      case 'in_progress':
        return AppColors.info;
      default:
        return AppColors.grey600;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
