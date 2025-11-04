import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';

import '../../../../app/theme.dart';

class PatientDetailsDialog extends StatelessWidget {
  final Patient patient;
  final VoidCallback? onAdmit;
  final VoidCallback? onScheduleAppointment;
  final VoidCallback? onBookOperation;
  final VoidCallback? onAssignNurse;

  const PatientDetailsDialog({
    super.key,
    required this.patient,
    this.onAdmit,
    this.onScheduleAppointment,
    this.onBookOperation,
    this.onAssignNurse,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      elevation: 8,
      child: Container(
        width: 700,
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Enhanced Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: AppColors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'patient_details'.tr(),
                          style: AppTextStyles.heading3.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          patient.fullName,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.2),
                      borderRadius: AppBorderRadius.borderRadiusMD,
                    ),
                    child: Text(
                      patient.patientId,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quick Stats Row
                    _buildQuickStatsRow(),
                    const SizedBox(height: 10),

                    // Personal Information Section
                    _buildSectionHeader(
                      'personal_info'.tr(),
                      Icons.person_outlined,
                    ),
                    const SizedBox(height: 10),
                    _buildNameCard(
                      'full_name'.tr(),
                      patient.fullName,
                      Icons.badge_outlined,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 24,
                      runSpacing: 16,
                      children: [
                        _buildInfoCard(
                          'age'.tr(),
                          '${patient.age}',
                          Icons.cake_outlined,
                        ),
                        _buildInfoCard(
                          'gender'.tr(),
                          patient.gender.tr(),
                          Icons.female_outlined,
                        ),
                        _buildInfoCard(
                          'insurance'.tr(),
                          patient.hasInsurance ? 'yes'.tr() : 'no'.tr(),
                          Icons.credit_card_outlined,
                          color: patient.hasInsurance ? AppColors.success : AppColors.grey400,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Contact Information Section
                    _buildSectionHeader(
                      'contact_info'.tr(),
                      Icons.contact_phone_outlined,
                    ),
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 24,
                      runSpacing: 16,
                      children: [
                        _buildInfoCard(
                          'phone'.tr(),
                          patient.phone,
                          Icons.phone_iphone_outlined,
                        ),
                        _buildInfoCard(
                          'address'.tr(),
                          patient.address,
                          Icons.location_on_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Medical Information Section
                    _buildSectionHeader(
                      'medical_info'.tr(),
                      Icons.medical_services_outlined,
                    ),
                    const SizedBox(height: 10),

                    if (patient.symptoms != null &&
                        patient.symptoms!.isNotEmpty)
                      _buildDetailCard(
                        'symptoms'.tr(),
                        patient.symptoms!,
                        Icons.sick_outlined,
                      ),

                    if (patient.medicalHistory != null &&
                        patient.medicalHistory!.isNotEmpty)
                      _buildDetailCard(
                        'medical_history'.tr(),
                        patient.medicalHistory!,
                        Icons.history_outlined,
                      ),

                    if (patient.hasInsurance && patient.insuranceDetails != null &&
                        patient.insuranceDetails!.isNotEmpty)
                      _buildInsuranceDetailsCard(patient.insuranceDetails!),

                    const SizedBox(height: 10),

                    // Dates Section
                    _buildSectionHeader(
                      'dates'.tr(),
                      Icons.calendar_today_outlined,
                    ),
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 24,
                      runSpacing: 16,
                      children: [
                        _buildInfoCard(
                          'admission_date'.tr(),
                          _formatDate(patient.createdAt),
                          Icons.event_available_outlined,
                        ),
                        if (patient.updatedAt != null)
                          _buildInfoCard(
                            'last_updated'.tr(),
                            _formatDate(patient.updatedAt!),
                            Icons.update_outlined,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Enhanced Actions
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                border: Border(
                  top: BorderSide(color: AppColors.grey200),
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Quick Actions
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'quick_actions'.tr(),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.grey600,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (onScheduleAppointment != null)
                            _buildActionChip(
                              icon: Icons.calendar_today_rounded,
                              label: 'appointment'.tr(),
                              onPressed: onScheduleAppointment,
                              color: AppColors.info,
                            ),
                          if (onAdmit != null)
                            _buildActionChip(
                              icon: Icons.hotel_rounded,
                              label: 'admit'.tr(),
                              onPressed: onAdmit,
                              color: AppColors.success,
                            ),
                          if (onBookOperation != null)
                            _buildActionChip(
                              icon: Icons.medical_services_rounded,
                              label: 'operation'.tr(),
                              onPressed: onBookOperation,
                              color: AppColors.warning,
                            ),
                          if (onAssignNurse != null)
                            _buildActionChip(
                              icon: Icons.medical_information_rounded,
                              label: 'nurse_service'.tr(),
                              onPressed: onAssignNurse,
                              color: AppColors.secondary,
                            ),
                        ],
                      ),
                    ],
                  ),

                  // Report Actions
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'reports'.tr(),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.grey600,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTextButton(
                            icon: Icons.medical_services_outlined,
                            label: 'view_history'.tr(),
                            onPressed: () {
                              // TODO: Implement medical history view
                            },
                          ),
                          const SizedBox(width: 12),
                          _buildElevatedButton(
                            icon: Icons.print_outlined,
                            label: 'generate_report'.tr(),
                            onPressed: () {
                              // TODO: Implement report generation
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsuranceDetailsCard(String insuranceDetails) {
    final details = _parseInsuranceDetails(insuranceDetails);
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.credit_card_outlined,
                color: AppColors.info,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'insurance_details'.tr(),
                style: AppTextStyles.body.copyWith(
                  color: AppColors.info,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (details['provider'] != null)
            _buildInsuranceDetailRow('provider'.tr(), details['provider']!),
          if (details['policyNumber'] != null)
            _buildInsuranceDetailRow('policy_number'.tr(), details['policyNumber']!),
          if (details['expiryDate'] != null)
            _buildInsuranceDetailRow('expiry_date'.tr(), details['expiryDate']!),
          if (details['notes'] != null)
            _buildInsuranceDetailRow('notes'.tr(), details['notes']!, isMultiLine: true),
        ],
      ),
    );
  }

  Widget _buildInsuranceDetailRow(String label, String value, {bool isMultiLine = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.grey600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body,
              maxLines: isMultiLine ? 3 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, String> _parseInsuranceDetails(String insuranceDetails) {
    final details = <String, String>{};
    try {
      final lines = insuranceDetails.split('\n');
      for (final line in lines) {
        if (line.startsWith('Provider:')) {
          details['provider'] = line.replaceFirst('Provider:', '').trim();
        } else if (line.startsWith('Policy Number:')) {
          details['policyNumber'] = line.replaceFirst('Policy Number:', '').trim();
        } else if (line.startsWith('Expiry Date:')) {
          details['expiryDate'] = line.replaceFirst('Expiry Date:', '').trim();
        } else if (line.startsWith('Notes:')) {
          details['notes'] = line.replaceFirst('Notes:', '').trim();
        }
      }
    } catch (e) {
      // If parsing fails, put everything in notes
      details['notes'] = insuranceDetails;
    }
    return details;
  }

  // ... Rest of the existing methods remain the same (buildQuickStatsRow, buildSectionHeader, etc.)
  Widget _buildQuickStatsRow() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: AppBorderRadius.borderRadiusLG,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.person_outlined,
            'patient_type'.tr(),
            patient.type.tr(),
            _getTypeColor(patient.type),
          ),
          _buildStatItem(
            Icons.cake_outlined,
            'age'.tr(),
            '${patient.age}',
            AppColors.info,
          ),
          _buildStatItem(
            Icons.calendar_today_outlined,
            'registered'.tr(),
            _formatDateShort(patient.createdAt),
            AppColors.success,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.grey600,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: AppBorderRadius.borderRadiusLG,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon,
      {bool isMultiLine = false, Color? color}) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color ?? AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey600,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w500,
              color: color,
            ),
            maxLines: isMultiLine ? 3 : 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildNameCard(String label, String value, IconData icon,
      {bool isMultiLine = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey600,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w500,
            ),
            maxLines: isMultiLine ? 3 : 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(String label, String value, IconData icon) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
            child: Text(
              value,
              style: AppTextStyles.body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required Color color,
  }) {
    return ActionChip(
      avatar: Icon(
        icon,
        size: 16,
        color: color,
      ),
      label: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
      backgroundColor: color.withValues(alpha: .1),
      onPressed: onPressed,
    );
  }

  Widget _buildTextButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildElevatedButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'inpatient':
        return AppColors.success;
      case 'outpatient':
        return AppColors.info;
      case 'emergency':
        return AppColors.error;
      default:
        return AppColors.grey400;
    }
  }

  String _formatDate(DateTime date) {
    return '${_formatDateShort(date)} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateShort(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}