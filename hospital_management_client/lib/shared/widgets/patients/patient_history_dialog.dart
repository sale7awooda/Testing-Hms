// shared/widgets/patients/patient_history_dialog.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import '../../../app/theme.dart';

class PatientHistoryDialog extends ConsumerWidget {
  final Patient patient;

  const PatientHistoryDialog({super.key, required this.patient});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(patientHistoryProvider(patient.id.toString()));

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: 800,
        height: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.history, color: AppColors.primary, size: 24),
                const SizedBox(width: 12),
                Text(
                  'patient_history'.tr(),
                  style: AppTextStyles.heading2.copyWith(color: AppColors.primary),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${patient.fullName} (${patient.patientId})',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            
            // History List
            Expanded(
              child: historyAsync.when(
                data: (historyResponse) {
                  if (historyResponse.history.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: AppColors.grey400),
                          const SizedBox(height: 16),
                          Text(
                            'no_history_found'.tr(),
                            style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: historyResponse.history.length,
                    itemBuilder: (context, index) {
                      final record = historyResponse.history[index];
                      return _HistoryItem(record: record);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text('error_loading_history'.tr()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final dynamic record; // This would be your history record model

  const _HistoryItem({required this.record});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: _getActionIcon(record.actionType),
        title: Text(_getActionTitle(record.actionType)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_getActionDescription(record.actionDetails)),
            const SizedBox(height: 4),
            Text(
              '${_formatDate(record.performedAt)} • By: ${record.performedByName}',
              style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
            ),
          ],
        ),
        trailing: _getStatusChip(record.actionDetails['status']),
      ),
    );
  }

  Widget _getActionIcon(String actionType) {
    IconData icon;
    Color color;

    switch (actionType) {
      case 'appointment':
        icon = Icons.calendar_today;
        color = AppColors.primary;
        break;
      case 'admission':
        icon = Icons.hotel;
        color = AppColors.warning;
        break;
      case 'operation':
        icon = Icons.medical_services;
        color = AppColors.success;
        break;
      case 'nurse_assignment':
        icon = Icons.local_hospital;
        color = AppColors.info;
        break;
      case 'lab_test':
        icon = Icons.science;
        color = AppColors.primary;
        break;
      case 'emergency':
        icon = Icons.emergency;
        color = AppColors.error;
        break;
      default:
        icon = Icons.history;
        color = AppColors.grey600;
    }

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: .1),
      child: Icon(icon, color: color, size: 20),
    );
  }

  String _getActionTitle(String actionType) {
    switch (actionType) {
      case 'appointment': return 'appointment'.tr();
      case 'admission': return 'room_admission'.tr();
      case 'operation': return 'operation'.tr();
      case 'nurse_assignment': return 'nurse_assignment'.tr();
      case 'lab_test': return 'lab_test'.tr();
      case 'emergency': return 'emergency'.tr();
      default: return actionType;
    }
  }

  String _getActionDescription(dynamic actionDetails) {
    // Customize based on your action details structure
    if (actionDetails is Map) {
      if (actionDetails['type'] != null) {
        return '${actionDetails['type']} - ${actionDetails['staff_name'] ?? ''}';
      }
      return actionDetails.toString();
    }
    return actionDetails?.toString() ?? '';
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  Widget _getStatusChip(String? status) {
    if (status == null) return const SizedBox.shrink();

    Color color;
    switch (status) {
      case 'completed':
      case 'confirmed':
      case 'paid':
        color = AppColors.success;
        break;
      case 'pending_payment':
      case 'scheduled':
        color = AppColors.warning;
        break;
      case 'cancelled':
      case 'refunded':
        color = AppColors.error;
        break;
      default:
        color = AppColors.grey600;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        status.tr(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// Provider for patient history
final patientHistoryProvider = FutureProvider.family<dynamic, String>((ref, patientId) async {
  // This would call your API to get patient history
  // For now, return empty
  return {'history': []};
});