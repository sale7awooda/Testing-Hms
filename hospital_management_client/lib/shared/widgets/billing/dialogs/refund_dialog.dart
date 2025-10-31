// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class RefundDialog extends ConsumerStatefulWidget {
//   final Bill bill;
//   final VoidCallback onRefundSuccess;

//   const RefundDialog({
//     super.key,
//     required this.bill,
//     required this.onRefundSuccess,
//   });

//   @override
//   ConsumerState<RefundDialog> createState() => _RefundDialogState();
// }

// class _RefundDialogState extends ConsumerState<RefundDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final _amountController = TextEditingController();
//   final _reasonController = TextEditingController();
//   final _notesController = TextEditingController();
//   final _referenceNumberController = TextEditingController();

//   String _selectedRefundMethod = 'cash';
//   bool _isProcessing = false;

//   final List<String> _refundMethods = [
//     'cash',
//     'bank_transfer',
//     'card_refund',
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _amountController.text = widget.bill.paidAmount.toStringAsFixed(2);
//   }

//   @override
//   void dispose() {
//     _amountController.dispose();
//     _reasonController.dispose();
//     _notesController.dispose();
//     _referenceNumberController.dispose();
//     super.dispose();
//   }

//   double get _maxAmount => widget.bill.paidAmount;
//   double get _minAmount => 0.01;

//   void _processRefund() async {
//     if (!_formKey.currentState!.validate()) return;

//     final amount = double.tryParse(_amountController.text) ?? 0;
//     if (amount < _minAmount || amount > _maxAmount) {
//       SmartDialog.showToast('invalid_amount'.tr());
//       return;
//     }

//     if (_reasonController.text.isEmpty) {
//       SmartDialog.showToast('refund_reason_required'.tr());
//       return;
//     }

//     setState(() {
//       _isProcessing = true;
//     });

//     final refundRequest = RefundRequest(
//       amount: amount,
//       refundMethod: _selectedRefundMethod,
//       referenceNumber: _referenceNumberController.text.isNotEmpty
//           ? _referenceNumberController.text
//           : null,
//       reason: _reasonController.text,
//       notes: _notesController.text.isNotEmpty ? _notesController.text : null,
//     );

//     final result = await ref
//         .read(billingProvider.notifier)
//         .processRefund(widget.bill.id, refundRequest);

//     setState(() {
//       _isProcessing = false;
//     });

//     if (result.isSuccess) {
//       SmartDialog.dismiss();
//       widget.onRefundSuccess();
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
//         constraints: const BoxConstraints(maxHeight: 700),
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
//                       _buildBillSummary(),
//                       const SizedBox(height: 20),
//                       _buildRefundMethodSelection(),
//                       const SizedBox(height: 20),
//                       _buildAmountField(),
//                       const SizedBox(height: 20),
//                       _buildReasonField(),
//                       const SizedBox(height: 20),
//                       if (_selectedRefundMethod != 'cash')
//                         _buildReferenceField(),
//                       const SizedBox(height: 20),
//                       _buildNotesField(),
//                       const SizedBox(height: 20),
//                       _buildWarningMessage(),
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
//             color: AppColors.warning.withValues(alpha:.1),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(
//             Icons.refresh,
//             color: AppColors.warning,
//             size: 24,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Text(
//             'process_refund'.tr(),
//             style: AppTextStyles.heading2.copyWith(color: AppColors.warning),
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

//   Widget _buildBillSummary() {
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
//                         widget.bill.billNumber,
//                         style: AppTextStyles.body.copyWith(
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                       Text(
//                         widget.bill.patientName ?? 'Unknown Patient',
//                         style: AppTextStyles.body.copyWith(
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: widget.bill.statusColor.withValues(alpha:.1),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(color: widget.bill.statusColor),
//                   ),
//                   child: Text(
//                     widget.bill.statusDisplay,
//                     style: AppTextStyles.bodySmall.copyWith(
//                       color: widget.bill.statusColor,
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
//                 _RefundDetailItem(
//                   label: 'total_paid'.tr(),
//                   value: '${widget.bill.paidAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 _RefundDetailItem(
//                   label: 'available_for_refund'.tr(),
//                   value: '${widget.bill.paidAmount.toStringAsFixed(2)} SDG',
//                   isHighlighted: true,
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildRefundMethodSelection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'refund_method'.tr(),
//           style: AppTextStyles.body.copyWith(
//             fontWeight: FontWeight.w600,
//             color: AppColors.grey800,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Wrap(
//           spacing: 12,
//           runSpacing: 12,
//           children: _refundMethods.map((method) {
//             final isSelected = _selectedRefundMethod == method;
//             return FilterChip(
//               label: Text(method.tr()),
//               selected: isSelected,
//               onSelected: (selected) {
//                 setState(() {
//                   _selectedRefundMethod = method;
//                 });
//               },
//               backgroundColor: Colors.white,
//               selectedColor: AppColors.warning.withValues(alpha:.1),
//               checkmarkColor: AppColors.warning,
//               labelStyle: AppTextStyles.bodySmall.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: isSelected ? AppColors.warning : AppColors.grey800,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 side: BorderSide(
//                   color: isSelected ? AppColors.warning : AppColors.grey400,
//                   width: isSelected ? 2 : 1,
//                 ),
//               ),
//             );
//           }).toList(),
//         ),
//       ],
//     );
//   }

//   Widget _buildAmountField() {
//     return TextFormField(
//       controller: _amountController,
//       decoration: InputDecoration(
//         labelText: 'refund_amount'.tr(),
//         hintText: 'enter_refund_amount'.tr(),
//         prefixIcon: const Icon(Icons.attach_money),
//         suffixText: 'SDG',
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//       keyboardType: TextInputType.number,
//       validator: (value) {
//         if (value == null || value.isEmpty) {
//           return 'amount_required'.tr();
//         }
//         final amount = double.tryParse(value);
//         if (amount == null) {
//           return 'invalid_amount_format'.tr();
//         }
//         if (amount < _minAmount) {
//           return 'amount_too_small'.tr();
//         }
//         if (amount > _maxAmount) {
//           return 'amount_exceeds_paid'.tr();
//         }
//         return null;
//       },
//     );
//   }

//   Widget _buildReasonField() {
//     return TextFormField(
//       controller: _reasonController,
//       decoration: InputDecoration(
//         labelText: 'refund_reason'.tr(),
//         hintText: 'enter_refund_reason'.tr(),
//         prefixIcon: const Icon(Icons.description),
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//       maxLines: 2,
//       validator: (value) {
//         if (value == null || value.isEmpty) {
//           return 'refund_reason_required'.tr();
//         }
//         return null;
//       },
//     );
//   }

//   Widget _buildReferenceField() {
//     return TextFormField(
//       controller: _referenceNumberController,
//       decoration: InputDecoration(
//         labelText: 'reference_number'.tr(),
//         hintText: 'enter_reference_number'.tr(),
//         prefixIcon: const Icon(Icons.numbers),
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//     );
//   }

//   Widget _buildNotesField() {
//     return TextFormField(
//       controller: _notesController,
//       decoration: InputDecoration(
//         labelText: 'notes_optional'.tr(),
//         hintText: 'enter_additional_notes'.tr(),
//         prefixIcon: const Icon(Icons.notes),
//         border: OutlineInputBorder(
//           borderRadius: AppBorderRadius.borderRadiusMD,
//         ),
//       ),
//       maxLines: 3,
//     );
//   }

//   Widget _buildWarningMessage() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppColors.warning.withValues(alpha:.1),
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: AppColors.warning.withValues(alpha:.3)),
//       ),
//       child: Row(
//         children: [
//           Icon(
//             Icons.warning,
//             color: AppColors.warning,
//             size: 20,
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               'refund_warning_message'.tr(),
//               style: AppTextStyles.bodySmall.copyWith(
//                 color: AppColors.warning,
//               ),
//             ),
//           ),
//         ],
//       ),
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
//           onPressed: _isProcessing ? null : _processRefund,
//           style: FilledButton.styleFrom(
//             backgroundColor: AppColors.warning,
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
//               : Text('process_refund'.tr()),
//         ),
//       ],
//     );
//   }
// }

// class _RefundDetailItem extends StatelessWidget {
//   final String label;
//   final String value;
//   final bool isHighlighted;

//   const _RefundDetailItem({
//     required this.label,
//     required this.value,
//     this.isHighlighted = false,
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
//             color: isHighlighted ? AppColors.warning : AppColors.grey800,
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

class RefundDialog extends ConsumerStatefulWidget {
  final Bill bill;
  final VoidCallback onRefundProcessed;

  const RefundDialog({
    super.key,
    required this.bill,
    required this.onRefundProcessed,
  });

  @override
  ConsumerState<RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends ConsumerState<RefundDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceNumberController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _selectedRefundMethod = 'cash';
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.bill.paidAmount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceNumberController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _processRefund() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      SmartDialog.showToast('please_enter_valid_amount'.tr());
      return;
    }

    if (amount > widget.bill.paidAmount) {
      SmartDialog.showToast('refund_amount_exceeds_paid'.tr());
      return;
    }

    if (_reasonController.text.isEmpty) {
      SmartDialog.showToast('please_enter_refund_reason'.tr());
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final refundData = {
        'refund_amount': amount,
        'refund_method': _selectedRefundMethod,
        'reference_number': _referenceNumberController.text.isNotEmpty ? _referenceNumberController.text : null,
        'reason': _reasonController.text,
        'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
      };

      final result = await ref.read(billingProvider.notifier).processRefund(
        widget.bill.id,
        refundData,
      );

      if (result.isSuccess) {
        SmartDialog.showToast('refund_processed_successfully'.tr());
        widget.onRefundProcessed();
        SmartDialog.dismiss();
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.showToast('error_processing_refund'.tr());
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxRefundAmount = widget.bill.paidAmount;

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
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: AppBorderRadius.borderRadiusLG,
                    ),
                    child: Icon(Icons.currency_exchange, color: AppColors.error, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'process_refund'.tr(),
                      style: AppTextStyles.heading2.copyWith(color: AppColors.error),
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

              // Bill Information
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'bill_information'.tr(),
                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.bill.billNumber, style: AppTextStyles.body),
                                Text(widget.bill.patientName ?? '', style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${maxRefundAmount.toStringAsFixed(2)} SDG',
                                style: AppTextStyles.heading3.copyWith(color: AppColors.error),
                              ),
                              Text('paid_amount'.tr(), style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Refund Method
              Text(
                'refund_method'.tr(),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _RefundMethodChip(
                    method: 'cash',
                    label: 'cash'.tr(),
                    icon: Icons.money,
                    isSelected: _selectedRefundMethod == 'cash',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedRefundMethod = 'cash');
                      }
                    },
                  ),
                  _RefundMethodChip(
                    method: 'bank_transfer',
                    label: 'bank_transfer'.tr(),
                    icon: Icons.account_balance,
                    isSelected: _selectedRefundMethod == 'bank_transfer',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedRefundMethod = 'bank_transfer');
                      }
                    },
                  ),
                  _RefundMethodChip(
                    method: 'card_refund',
                    label: 'card_refund'.tr(),
                    icon: Icons.credit_card,
                    isSelected: _selectedRefundMethod == 'card_refund',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedRefundMethod = 'card_refund');
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Amount
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'refund_amount'.tr(),
                  hintText: 'enter_refund_amount'.tr(),
                  prefixIcon: const Icon(Icons.attach_money),
                  suffixText: 'SDG',
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'please_enter_amount'.tr();
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'please_enter_valid_amount'.tr();
                  }
                  if (amount > maxRefundAmount) {
                    return 'amount_exceeds_paid'.tr(args: [maxRefundAmount.toStringAsFixed(2)]);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Reason (Required)
              TextFormField(
                controller: _reasonController,
                decoration: InputDecoration(
                  labelText: 'refund_reason'.tr(),
                  hintText: 'enter_refund_reason'.tr(),
                  prefixIcon: const Icon(Icons.info),
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'please_enter_refund_reason'.tr();
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Reference Number (for non-cash methods)
              if (_selectedRefundMethod != 'cash') ...[
                TextFormField(
                  controller: _referenceNumberController,
                  decoration: InputDecoration(
                    labelText: 'reference_number'.tr(),
                    hintText: 'enter_reference_number'.tr(),
                    prefixIcon: const Icon(Icons.confirmation_number),
                    border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                  ),
                  validator: (value) {
                    if (_selectedRefundMethod != 'cash' && (value == null || value.isEmpty)) {
                      return 'please_enter_reference_number'.tr();
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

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

              // Warning Message
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: AppBorderRadius.borderRadiusMD,
                  border: Border.all(color: AppColors.warning),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: AppColors.warning, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'refund_warning_message'.tr(),
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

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
                    onPressed: _isProcessing ? null : _processRefund,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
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
                        : Text('process_refund'.tr()),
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

class _RefundMethodChip extends StatelessWidget {
  final String method;
  final String label;
  final IconData icon;
  final bool isSelected;
  final Function(bool) onSelected;

  const _RefundMethodChip({
    required this.method,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: onSelected,
      backgroundColor: Colors.white,
      selectedColor: AppColors.error.withValues(alpha: 0.1),
      checkmarkColor: AppColors.error,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(
          color: isSelected ? AppColors.error : AppColors.grey400,
          width: isSelected ? 2 : 1,
        ),
      ),
    );
  }
}