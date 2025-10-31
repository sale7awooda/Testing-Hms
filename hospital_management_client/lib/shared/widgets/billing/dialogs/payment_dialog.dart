// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class PaymentDialog extends ConsumerStatefulWidget {
//   final Bill bill;
//   final VoidCallback onPaymentSuccess;

//   const PaymentDialog({
//     super.key,
//     required this.bill,
//     required this.onPaymentSuccess,
//   });

//   @override
//   ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
// }

// class _PaymentDialogState extends ConsumerState<PaymentDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final _amountController = TextEditingController();
//   final _transactionIdController = TextEditingController();
//   final _referenceNumberController = TextEditingController();
//   final _notesController = TextEditingController();

//   String _selectedPaymentMethod = 'cash';
//   String? _selectedBankName;
//   bool _isProcessing = false;

//   final List<String> _paymentMethods = [
//     'cash',
//     'card',
//     'banking',
//     'online',
//   ];

//   final Map<String, List<String>> _bankOptions = {
//     'banking': [
//       'Bank of Sudan',
//       'Omdurman National Bank',
//       'Sudanese Egyptian Bank',
//       'Agricultural Bank of Sudan',
//       'Animal Resources Bank',
//       'Savings and Social Development Bank',
//     ],
//     'online': [
//       'Bankak',
//       'Mona',
//       'PayPal',
//       'Stripe',
//     ],
//   };

//   @override
//   void initState() {
//     super.initState();
//     _amountController.text = widget.bill.balanceAmount.toStringAsFixed(2);
//   }

//   @override
//   void dispose() {
//     _amountController.dispose();
//     _transactionIdController.dispose();
//     _referenceNumberController.dispose();
//     _notesController.dispose();
//     super.dispose();
//   }

//   double get _maxAmount => widget.bill.balanceAmount;
//   double get _minAmount => 0.01;

//   void _processPayment() async {
//     if (!_formKey.currentState!.validate()) return;

//     final amount = double.tryParse(_amountController.text) ?? 0;
//     if (amount < _minAmount || amount > _maxAmount) {
//       SmartDialog.showToast('invalid_amount'.tr());
//       return;
//     }

//     setState(() {
//       _isProcessing = true;
//     });

//     final paymentRequest = PaymentRequest(
//       amount: amount,
//       paymentMethod: _selectedPaymentMethod,
//       bankName: _selectedBankName,
//       transactionId: _transactionIdController.text.isNotEmpty 
//           ? _transactionIdController.text 
//           : null,
//       referenceNumber: _referenceNumberController.text.isNotEmpty
//           ? _referenceNumberController.text
//           : null,
//       notes: _notesController.text.isNotEmpty ? _notesController.text : null,
//     );

//     final result = await ref
//         .read(billingProvider.notifier)
//         .processPayment(widget.bill.id, paymentRequest);

//     setState(() {
//       _isProcessing = false;
//     });

//     if (result.isSuccess) {
//       SmartDialog.dismiss();
//       widget.onPaymentSuccess();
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
//                       _buildPaymentMethodSelection(),
//                       const SizedBox(height: 20),
//                       _buildAmountField(),
//                       const SizedBox(height: 20),
//                       if (_selectedPaymentMethod == 'banking' || 
//                           _selectedPaymentMethod == 'online') 
//                         _buildBankSelection(),
//                       const SizedBox(height: 20),
//                       _buildTransactionDetails(),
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
//             color: AppColors.success.withValues(alpha:.1),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(
//             Icons.payment,
//             color: AppColors.success,
//             size: 24,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Text(
//             'process_payment'.tr(),
//             style: AppTextStyles.heading2.copyWith(color: AppColors.success),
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
//                     color: widget.bill.statusColor.withValues(alpha: .1),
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
//                 _BillDetailItem(
//                   label: 'total_amount'.tr(),
//                   value: '${widget.bill.finalAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 _BillDetailItem(
//                   label: 'paid_amount'.tr(),
//                   value: '${widget.bill.paidAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 _BillDetailItem(
//                   label: 'balance'.tr(),
//                   value: '${widget.bill.balanceAmount.toStringAsFixed(2)} SDG',
//                   isHighlighted: true,
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildPaymentMethodSelection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'payment_method'.tr(),
//           style: AppTextStyles.body.copyWith(
//             fontWeight: FontWeight.w600,
//             color: AppColors.grey800,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Wrap(
//           spacing: 12,
//           runSpacing: 12,
//           children: _paymentMethods.map((method) {
//             final isSelected = _selectedPaymentMethod == method;
//             return FilterChip(
//               label: Text(method.tr()),
//               selected: isSelected,
//               onSelected: (selected) {
//                 setState(() {
//                   _selectedPaymentMethod = method;
//                   _selectedBankName = null;
//                   _transactionIdController.clear();
//                   _referenceNumberController.clear();
//                 });
//               },
//               backgroundColor: Colors.white,
//               selectedColor: AppColors.primary.withValues(alpha:.1),
//               checkmarkColor: AppColors.primary,
//               labelStyle: AppTextStyles.bodySmall.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: isSelected ? AppColors.primary : AppColors.grey800,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 side: BorderSide(
//                   color: isSelected ? AppColors.primary : AppColors.grey400,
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
//         labelText: 'payment_amount'.tr(),
//         hintText: 'enter_payment_amount'.tr(),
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
//           return 'amount_exceeds_balance'.tr();
//         }
//         return null;
//       },
//     );
//   }

//   Widget _buildBankSelection() {
//     final banks = _bankOptions[_selectedPaymentMethod] ?? [];

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'select_bank'.tr(),
//           style: AppTextStyles.body.copyWith(
//             fontWeight: FontWeight.w600,
//             color: AppColors.grey800,
//           ),
//         ),
//         const SizedBox(height: 8),
//         DropdownMenu<String>(
//           initialSelection: _selectedBankName,
//           label: Text('bank_name'.tr()),
//           onSelected: (value) {
//             setState(() {
//               _selectedBankName = value;
//             });
//           },
//           dropdownMenuEntries: [
//             DropdownMenuEntry<String>(
//               value: 'null',
//               label: 'select_bank'.tr(),
//             ),
//             ...banks.map((bank) {
//               return DropdownMenuEntry<String>(
//                 value: bank,
//                 label: bank,
//               );
//             }),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildTransactionDetails() {
//     if (_selectedPaymentMethod == 'cash') {
//       return const SizedBox();
//     }

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'transaction_details'.tr(),
//           style: AppTextStyles.body.copyWith(
//             fontWeight: FontWeight.w600,
//             color: AppColors.grey800,
//           ),
//         ),
//         const SizedBox(height: 12),
//         if (_selectedPaymentMethod != 'cash') ...[
//           TextFormField(
//             controller: _transactionIdController,
//             decoration: InputDecoration(
//               labelText: 'transaction_id'.tr(),
//               hintText: 'enter_transaction_id'.tr(),
//               prefixIcon: const Icon(Icons.receipt),
//               border: OutlineInputBorder(
//                 borderRadius: AppBorderRadius.borderRadiusMD,
//               ),
//             ),
//           ),
//           const SizedBox(height: 12),
//         ],
//         TextFormField(
//           controller: _referenceNumberController,
//           decoration: InputDecoration(
//             labelText: 'reference_number'.tr(),
//             hintText: 'enter_reference_number'.tr(),
//             prefixIcon: const Icon(Icons.numbers),
//             border: OutlineInputBorder(
//               borderRadius: AppBorderRadius.borderRadiusMD,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildNotesField() {
//     return TextFormField(
//       controller: _notesController,
//       decoration: InputDecoration(
//         labelText: 'notes_optional'.tr(),
//         hintText: 'enter_payment_notes'.tr(),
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
//           onPressed: _isProcessing ? null : _processPayment,
//           style: FilledButton.styleFrom(
//             backgroundColor: AppColors.success,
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
//               : Text('process_payment'.tr()),
//         ),
//       ],
//     );
//   }
// }

// class _BillDetailItem extends StatelessWidget {
//   final String label;
//   final String value;
//   final bool isHighlighted;

//   const _BillDetailItem({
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
//             color: isHighlighted ? AppColors.success : AppColors.grey800,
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

class PaymentDialog extends ConsumerStatefulWidget {
  final Bill bill;
  final VoidCallback onPaymentProcessed;

  const PaymentDialog({
    super.key,
    required this.bill,
    required this.onPaymentProcessed,
  });

  @override
  ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _transactionIdController = TextEditingController();
  final TextEditingController _referenceNumberController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _selectedPaymentMethod = 'cash';
  DateTime? _transactionDate;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.bill.balanceAmount.toStringAsFixed(2);
    _transactionDate = DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _transactionIdController.dispose();
    _referenceNumberController.dispose();
    _bankNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      SmartDialog.showToast('please_enter_valid_amount'.tr());
      return;
    }

    if (amount > widget.bill.balanceAmount) {
      SmartDialog.showToast('payment_amount_exceeds_balance'.tr());
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final paymentData = {
        'amount': amount,
        'payment_method': _selectedPaymentMethod,
        'bank_name': _bankNameController.text.isNotEmpty ? _bankNameController.text : null,
        'transaction_id': _transactionIdController.text.isNotEmpty ? _transactionIdController.text : null,
        'reference_number': _referenceNumberController.text.isNotEmpty ? _referenceNumberController.text : null,
        'transaction_date': _transactionDate?.toIso8601String(),
        'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
      };

      final result = await ref.read(billingProvider.notifier).processPayment(
        widget.bill.id,
        paymentData,
      );

      if (result.isSuccess) {
        SmartDialog.showToast('payment_processed_successfully'.tr());
        widget.onPaymentProcessed();
        SmartDialog.dismiss();
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.showToast('error_processing_payment'.tr());
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _selectTransactionDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _transactionDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (picked != null) {
      setState(() {
        _transactionDate = picked;
      });
    }
  }

  bool get _showBankingFields {
    return _selectedPaymentMethod == 'mobile_banking' || 
           _selectedPaymentMethod == 'card' ||
           _selectedPaymentMethod == 'online';
  }

  @override
  Widget build(BuildContext context) {
    final remainingBalance = widget.bill.balanceAmount;
    final maxPaymentAmount = remainingBalance;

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
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: AppBorderRadius.borderRadiusLG,
                    ),
                    child: Icon(Icons.payment, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'process_payment'.tr(),
                      style: AppTextStyles.heading2.copyWith(color: AppColors.primary),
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
                                '${remainingBalance.toStringAsFixed(2)} SDG',
                                style: AppTextStyles.heading3.copyWith(color: AppColors.primary),
                              ),
                              Text('remaining_balance'.tr(), style: AppTextStyles.caption),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Payment Method
              Text(
                'payment_method'.tr(),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PaymentMethodChip(
                    method: 'cash',
                    label: 'cash'.tr(),
                    icon: Icons.money,
                    isSelected: _selectedPaymentMethod == 'cash',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPaymentMethod = 'cash');
                      }
                    },
                  ),
                  _PaymentMethodChip(
                    method: 'mobile_banking',
                    label: 'mobile_banking'.tr(),
                    icon: Icons.phone_android,
                    isSelected: _selectedPaymentMethod == 'mobile_banking',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPaymentMethod = 'mobile_banking');
                      }
                    },
                  ),
                  _PaymentMethodChip(
                    method: 'card',
                    label: 'card'.tr(),
                    icon: Icons.credit_card,
                    isSelected: _selectedPaymentMethod == 'card',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPaymentMethod = 'card');
                      }
                    },
                  ),
                  _PaymentMethodChip(
                    method: 'insurance',
                    label: 'insurance'.tr(),
                    icon: Icons.medical_services,
                    isSelected: _selectedPaymentMethod == 'insurance',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPaymentMethod = 'insurance');
                      }
                    },
                  ),
                  _PaymentMethodChip(
                    method: 'online',
                    label: 'online'.tr(),
                    icon: Icons.public,
                    isSelected: _selectedPaymentMethod == 'online',
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPaymentMethod = 'online');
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
                  labelText: 'payment_amount'.tr(),
                  hintText: 'enter_payment_amount'.tr(),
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
                  if (amount > maxPaymentAmount) {
                    return 'amount_exceeds_balance'.tr(args: [maxPaymentAmount.toStringAsFixed(2)]);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Transaction Date
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'transaction_date'.tr(),
                  hintText: 'select_transaction_date'.tr(),
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                ),
                controller: TextEditingController(
                  text: _transactionDate != null 
                    ? '${_transactionDate!.day}/${_transactionDate!.month}/${_transactionDate!.year}'
                    : ''
                ),
                onTap: _selectTransactionDate,
                readOnly: true,
              ),
              const SizedBox(height: 16),

              // Banking Fields (Conditional)
              if (_showBankingFields) ...[
                TextFormField(
                  controller: _bankNameController,
                  decoration: InputDecoration(
                    labelText: _selectedPaymentMethod == 'mobile_banking' 
                      ? 'bank_name'.tr()
                      : 'card_issuer'.tr(),
                    hintText: _selectedPaymentMethod == 'mobile_banking'
                      ? 'enter_bank_name'.tr()
                      : 'enter_card_issuer'.tr(),
                    prefixIcon: const Icon(Icons.account_balance),
                    border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                  ),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _transactionIdController,
                  decoration: InputDecoration(
                    labelText: 'transaction_id'.tr(),
                    hintText: 'enter_transaction_id'.tr(),
                    prefixIcon: const Icon(Icons.receipt),
                    border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Reference Number (for all methods except cash)
              if (_selectedPaymentMethod != 'cash') ...[
                TextFormField(
                  controller: _referenceNumberController,
                  decoration: InputDecoration(
                    labelText: 'reference_number'.tr(),
                    hintText: 'enter_reference_number'.tr(),
                    prefixIcon: const Icon(Icons.confirmation_number),
                    border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                  ),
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
                    onPressed: _isProcessing ? null : _processPayment,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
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
                        : Text('process_payment'.tr()),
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

class _PaymentMethodChip extends StatelessWidget {
  final String method;
  final String label;
  final IconData icon;
  final bool isSelected;
  final Function(bool) onSelected;

  const _PaymentMethodChip({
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
      selectedColor: AppColors.primary.withValues(alpha: 0.1),
      checkmarkColor: AppColors.primary,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.grey400,
          width: isSelected ? 2 : 1,
        ),
      ),
    );
  }
}