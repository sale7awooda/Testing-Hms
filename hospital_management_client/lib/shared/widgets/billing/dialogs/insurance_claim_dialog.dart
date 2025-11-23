// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class InsuranceClaimDialog extends ConsumerStatefulWidget {
//   final Bill claim;
//   final VoidCallback onUpdateSuccess;

//   const InsuranceClaimDialog({
//     super.key,
//     required this.claim,
//     required this.onUpdateSuccess,
//   });

//   @override
//   ConsumerState<InsuranceClaimDialog> createState() => _InsuranceClaimDialogState();
// }

// class _InsuranceClaimDialogState extends ConsumerState<InsuranceClaimDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final _paidAmountController = TextEditingController();
//   final _notesController = TextEditingController();

//   String _selectedStatus = 'pending';
//   bool _isProcessing = false;

//   final List<String> _statusOptions = [
//     'pending',
//     'submitted',
//     'approved',
//     'rejected',
//     'paid',
//   ];

//   final Map<String, Color> _statusColors = {
//     'pending': Colors.orange,
//     'submitted': Colors.blue,
//     'approved': Colors.green,
//     'rejected': Colors.red,
//     'paid': Colors.purple,
//   };

//   @override
//   void initState() {
//     super.initState();
//     _selectedStatus = widget.claim.insuranceClaimStatus ?? 'pending';
//     _paidAmountController.text = 
//         widget.claim.insurancePaidAmount.toStringAsFixed(2);
//   }

//   @override
//   void dispose() {
//     _paidAmountController.dispose();
//     _notesController.dispose();
//     super.dispose();
//   }

//   void _updateClaimStatus() async {
//     if (!_formKey.currentState!.validate()) return;

//     setState(() {
//       _isProcessing = true;
//     });

//     final update = InsuranceClaimUpdate(
//       insuranceClaimStatus: _selectedStatus,
//       insurancePaidAmount: _selectedStatus == 'paid' 
//           ? double.tryParse(_paidAmountController.text) 
//           : null,
//       insuranceNotes: _notesController.text.isNotEmpty 
//           ? _notesController.text 
//           : null,
//     );

//     final result = await ref
//         .read(billingProvider.notifier)
//         .updateInsuranceClaim(widget.claim.id, update);

//     setState(() {
//       _isProcessing = false;
//     });

//     if (result.isSuccess) {
//       SmartDialog.dismiss();
//       widget.onUpdateSuccess();
//     } else {
//       SmartDialog.showToast(result.error);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Dialog(
//       insetPadding: const EdgeInsets.all(20),
//       shape: RoundedRectangleBorder(
//         borderRadius: AppBorderRadius.borderRadiusXL,
//       ),
//       child: Container(
//         width: 600,
//         constraints: const BoxConstraints(maxHeight: 600),
//         padding: const EdgeInsets.all(24),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               _buildHeader(),
//               const SizedBox(height: 20),
//               Expanded(
//                 child: SingleChildScrollView(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       _buildClaimSummary(),
//                       const SizedBox(height: 20),
//                       _buildStatusSelection(),
//                       const SizedBox(height: 20),
//                       if (_selectedStatus == 'paid') _buildPaidAmountField(),
//                       const SizedBox(height: 20),
//                       _buildNotesField(),
//                     ],
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 20),
//               _buildActionButtons(),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader() {
//     return Row(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: AppColors.info.withValues(alpha:.1),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(
//             Icons.medical_services,
//             color: AppColors.info,
//             size: 24,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Text(
//             'update_insurance_claim'.tr(),
//             style: AppTextStyles.heading2.copyWith(color: AppColors.info),
//           ),
//         ),
//         IconButton(
//           icon: Container(
//             padding: const EdgeInsets.all(4),
//             decoration: BoxDecoration(
//               color: AppColors.grey200,
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Icon(Icons.close, size: 20),
//           ),
//           onPressed: () => SmartDialog.dismiss(),
//         ),
//       ],
//     );
//   }

//   Widget _buildClaimSummary() {
//     return Card(
//       color: AppColors.grey50,
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             Row(
//               children: [
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         widget.claim.billNumber,
//                         style: AppTextStyles.body.copyWith(
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                       Text(
//                         widget.claim.patientName ?? 'Unknown Patient',
//                         style: AppTextStyles.body.copyWith(
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                       if (widget.claim.insuranceClaimNumber != null)
//                         Text(
//                           widget.claim.insuranceClaimStatus!,
//                           style: AppTextStyles.caption.copyWith(
//                             color: AppColors.grey600,
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: _statusColors[widget.claim.insuranceClaimStatus]?.withValues(alpha:.1) ?? 
//                         AppColors.grey400.withValues(alpha:.1),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(
//                       color: _statusColors[widget.claim.insuranceClaimStatus] ?? AppColors.grey400,
//                     ),
//                   ),
//                   child: Text(
//                     _getStatusDisplay(widget.claim.insuranceClaimStatus ?? 'pending'),
//                     style: AppTextStyles.bodySmall.copyWith(
//                       color: _statusColors[widget.claim.insuranceClaimStatus] ?? AppColors.grey400,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceAround,
//               children: [
//                 _ClaimDetailItem(
//                   label: 'claim_amount'.tr(),
//                   value: '${widget.claim.finalAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 _ClaimDetailItem(
//                   label: 'insurance_paid'.tr(),
//                   value: '${widget.claim.insurancePaidAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 _ClaimDetailItem(
//                   label: 'patient_paid'.tr(),
//                   value: '${(widget.claim.paidAmount - widget.claim.insurancePaidAmount).toStringAsFixed(2)} SDG',
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildStatusSelection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'claim_status'.tr(),
//           style: AppTextStyles.body.copyWith(
//             fontWeight: FontWeight.w600,
//             color: AppColors.grey800,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Wrap(
//           spacing: 12,
//           runSpacing: 12,
//           children: _statusOptions.map((status) {
//             final isSelected = _selectedStatus == status;
//             final color = _statusColors[status] ?? AppColors.grey400;
            
//             return FilterChip(
//               label: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(
//                     _getStatusIcon(status),
//                     size: 16,
//                     color: isSelected ? Colors.white : color,
//                   ),
//                   const SizedBox(width: 6),
//                   Text(_getStatusDisplay(status)),
//                 ],
//               ),
//               selected: isSelected,
//               onSelected: (selected) {
//                 setState(() {
//                   _selectedStatus = status;
//                 });
//               },
//               backgroundColor: Colors.white,
//               selectedColor: color,
//               checkmarkColor: Colors.white,
//               labelStyle: AppTextStyles.bodySmall.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: isSelected ? Colors.white : color,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 side: BorderSide(
//                   color: isSelected ? color : AppColors.grey400,
//                   width: isSelected ? 2 : 1,
//                 ),
//               ),
//             );
//           }).toList(),
//         ),
//       ],
//     );
//   }

//   Widget _buildPaidAmountField() {
//     return TextFormField(
//       controller: _paidAmountController,
//       decoration: InputDecoration(
//         labelText: 'insurance_paid_amount'.tr(),
//         hintText: 'enter_amount_paid_by_insurance'.tr(),
//         prefixIcon: const Icon(Icons.attach_money),
//         suffixText: 'SDG',
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//       keyboardType: TextInputType.number,
//       validator: (value) {
//         if (_selectedStatus == 'paid') {
//           if (value == null || value.isEmpty) {
//             return 'paid_amount_required'.tr();
//           }
//           final amount = double.tryParse(value);
//           if (amount == null) {
//             return 'invalid_amount_format'.tr();
//           }
//           if (amount < 0) {
//             return 'amount_cannot_be_negative'.tr();
//           }
//           if (amount > widget.claim.finalAmount) {
//             return 'amount_exceeds_claim'.tr();
//           }
//         }
//         return null;
//       },
//     );
//   }

//   Widget _buildNotesField() {
//     return TextFormField(
//       controller: _notesController,
//       decoration: InputDecoration(
//         labelText: 'notes_optional'.tr(),
//         hintText: 'enter_claim_notes'.tr(),
//         prefixIcon: const Icon(Icons.notes),
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//       maxLines: 3,
//     );
//   }

//   Widget _buildActionButtons() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.end,
//       children: [
//         OutlinedButton(
//           onPressed: _isProcessing ? null : () => SmartDialog.dismiss(),
//           child: Text('cancel'.tr()),
//         ),
//         const SizedBox(width: 12),
//         FilledButton(
//           onPressed: _isProcessing ? null : _updateClaimStatus,
//           style: FilledButton.styleFrom(
//             backgroundColor: AppColors.info,
//           ),
//           child: _isProcessing
//               ? SizedBox(
//                   width: 20,
//                   height: 20,
//                   child: CircularProgressIndicator(
//                     strokeWidth: 2,
//                     color: AppColors.white,
//                   ),
//                 )
//               : Text('update_status'.tr()),
//         ),
//       ],
//     );
//   }

//   String _getStatusDisplay(String status) {
//     switch (status) {
//       case 'pending': return 'pending'.tr();
//       case 'submitted': return 'submitted'.tr();
//       case 'approved': return 'approved'.tr();
//       case 'rejected': return 'rejected'.tr();
//       case 'paid': return 'paid'.tr();
//       default: return status;
//     }
//   }

//   IconData _getStatusIcon(String status) {
//     switch (status) {
//       case 'pending': return Icons.pending;
//       case 'submitted': return Icons.send;
//       case 'approved': return Icons.check_circle;
//       case 'rejected': return Icons.cancel;
//       case 'paid': return Icons.attach_money;
//       default: return Icons.help;
//     }
//   }
// }

// class _ClaimDetailItem extends StatelessWidget {
//   final String label;
//   final String value;

//   const _ClaimDetailItem({
//     required this.label,
//     required this.value,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Text(
//           label,
//           style: AppTextStyles.caption.copyWith(
//             color: AppColors.grey600,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           value,
//           style: AppTextStyles.bodySmall.copyWith(
//             fontWeight: FontWeight.w700,
//             color: AppColors.grey800,
//           ),
//         ),
//       ],
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/app/theme.dart';

class UpdateClaimDialog extends ConsumerStatefulWidget {
  final InsuranceClaim claim;
  final VoidCallback onStatusUpdated;

  const UpdateClaimDialog({
    super.key,
    required this.claim,
    required this.onStatusUpdated,
  });

  @override
  ConsumerState<UpdateClaimDialog> createState() => _UpdateClaimDialogState();
}

class _UpdateClaimDialogState extends ConsumerState<UpdateClaimDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _approvedAmountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _selectedStatus = 'pending';
  // ignore: unused_field
  DateTime? _submissionDate;
  // ignore: unused_field
  DateTime? _approvalDate;
  // ignore: unused_field
  DateTime? _paymentDate;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.claim.status;
    _approvedAmountController.text = widget.claim.approvedAmount.toStringAsFixed(2);
    _notesController.text = widget.claim.notes ?? '';
  }

  @override
  void dispose() {
    _approvedAmountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _updateClaim() async {
    if (!_formKey.currentState!.validate()) return;

    final approvedAmount = double.tryParse(_approvedAmountController.text) ?? 0;
    if (approvedAmount < 0) {
      SmartDialog.showToast('please_enter_valid_amount'.tr());
      return;
    }

    if (approvedAmount > widget.claim.claimedAmount) {
      SmartDialog.showToast('approved_amount_exceeds_claimed'.tr());
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final updateData = {
        'status': _selectedStatus,
        'approved_amount': approvedAmount,
        'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
      };

      final result = await ref.read(billingProvider.notifier).updateInsuranceClaim(
        widget.claim.id,
        updateData,
      );

      if (result.isSuccess) {
        SmartDialog.showToast('claim_updated_successfully'.tr());
        widget.onStatusUpdated();
        SmartDialog.dismiss();
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.showToast('error_updating_claim'.tr());
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  // ignore: unused_element
  Future<void> _selectDate(DateTime? currentDate, Function(DateTime) onDateSelected) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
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
                      color: AppColors.info.withValues(alpha: 0.1),
                      borderRadius: AppBorderRadius.borderRadiusLG,
                    ),
                    child: Icon(Icons.medical_services, color: AppColors.info, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'update_claim_status'.tr(),
                      style: AppTextStyles.heading2.copyWith(color: AppColors.info),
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
              const SizedBox(height: 20),

              // Claim Information
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'claim_information'.tr(),
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.claim.claimNumber, style: AppTextStyles.body),
                                Text(widget.claim.patientName ?? '', style: AppTextStyles.caption),
                                Text(widget.claim.insuranceCompany, style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${widget.claim.claimedAmount.toStringAsFixed(2)} SDG',
                                style: AppTextStyles.heading3.copyWith(color: AppColors.info),
                              ),
                              Text('claimed_amount'.tr(), style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Status
              Text(
                'claim_status'.tr(),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'pending',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('pending'.tr()),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'submitted',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('submitted'.tr()),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'approved',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('approved'.tr()),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'rejected',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('rejected'.tr()),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'paid',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('paid'.tr()),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'claimed',
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.purple,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('claimed'.tr()),
                      ],
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedStatus = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Approved Amount
              TextFormField(
                controller: _approvedAmountController,
                decoration: InputDecoration(
                  labelText: 'approved_amount'.tr(),
                  hintText: 'enter_approved_amount'.tr(),
                  prefixIcon: const Icon(Icons.attach_money),
                  suffixText: 'SDG',
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'please_enter_approved_amount'.tr();
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount < 0) {
                    return 'please_enter_valid_amount'.tr();
                  }
                  if (amount > widget.claim.claimedAmount) {
                    return 'amount_exceeds_claimed'.tr(args: [widget.claim.claimedAmount.toStringAsFixed(2)]);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'notes'.tr(),
                  hintText: 'enter_notes_optional'.tr(),
                  prefixIcon: const Icon(Icons.note),
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isProcessing ? null : () => SmartDialog.dismiss(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text('cancel'.tr()),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _isProcessing ? null : _updateClaim,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.info,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: _isProcessing
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text('update_status'.tr()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}