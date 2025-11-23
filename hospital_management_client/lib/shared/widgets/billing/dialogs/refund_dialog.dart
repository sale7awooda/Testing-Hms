// lib/shared/widgets/appointments/refund_dialog.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';

class RefundDialog extends StatefulWidget {
  final Appointment appointment;
  final int billId;

  const RefundDialog({
    super.key,
    required this.appointment,
    required this.billId,
  });

  @override
  State<RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<RefundDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _transactionIdController = TextEditingController();
  final _otherNameController = TextEditingController();
  final _notesController = TextEditingController();

  // Refund method states
  String _selectedRefundMethod = 'cash'; // cash, mobile_banking, other
  String? _selectedMobileBankingProvider;
  String? _selectedBank;

  // Mobile banking providers
  final List<String> _mobileBankingProviders = [
    'Bankak',
    'Fawry',
    'O-cash',
    'Sahil',
    'Cashi',
    'Syper-Pay',
    'Other'
  ];

  // Refund reasons
  final List<String> _refundReasons = [
    'Appointment cancellation',
    'Patient request',
    'Service not provided',
    'Double payment',
    'Overpayment',
    'Insurance adjustment',
    'Other'
  ];
  String? _selectedRefundReason;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.appointment.serviceFee.toStringAsFixed(2);
    _selectedRefundReason = _refundReasons.first;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.refresh, color: AppColors.warning),
            const SizedBox(width: 8),
            Text('process_refund'.tr()),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAppointmentInfo(),
                  const SizedBox(height: 20),
                  _buildRefundReasonSection(),
                  const SizedBox(height: 20),
                  _buildAmountField(),
                  const SizedBox(height: 20),
                  _buildRefundMethodChips(),
                  const SizedBox(height: 20),
                  _buildDynamicFields(),
                  const SizedBox(height: 16),
                  _buildNotesField(),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('cancel'.tr()),
          ),
          FilledButton(
              onPressed: _validateAndSubmit,
              style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
              child: Text('process_refund'.tr()))
        ]);
  }

  Widget _buildAppointmentInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'refund_for'.tr(),
            style: AppTextStyles.caption.copyWith(color: AppColors.warning),
          ),
          const SizedBox(height: 4),
          Text(
            widget.appointment.patientName,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            '${widget.appointment.typeDisplay} - ${widget.appointment.serviceFee} SDG',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
          ),
          const SizedBox(height: 4),
          Text(
            'Bill #${widget.billId}',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildRefundReasonSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'refund_reason'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _refundReasons.map((reason) {
            final isSelected = _selectedRefundReason == reason;
            return FilterChip(
              label: Text(reason.tr()),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedRefundReason = reason;
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor: AppColors.warning.withValues(alpha: 0.1),
              checkmarkColor: AppColors.warning,
              labelStyle: AppTextStyles.body.copyWith(
                color: isSelected ? AppColors.warning : AppColors.grey800,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      decoration: InputDecoration(
        labelText: 'refund_amount'.tr(),
        prefixText: 'SDG ',
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: IconButton(
          icon: const Icon(Icons.restore),
          onPressed: () {
            setState(() {
              _amountController.text =
                  widget.appointment.serviceFee.toStringAsFixed(2);
            });
          },
          tooltip: 'restore_full_amount'.tr(),
        ),
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'refund_amount_required'.tr();
        }
        final amount = double.tryParse(value);
        if (amount == null || amount <= 0) {
          return 'valid_refund_amount_required'.tr();
        }
        if (amount > widget.appointment.serviceFee) {
          return 'refund_amount_cannot_exceed_original'.tr();
        }
        return null;
      },
    );
  }

  Widget _buildRefundMethodChips() {
    final methods = [
      _RefundMethod('cash', Icons.money_off, 'cash'.tr()),
      _RefundMethod(
          'mobile_banking', Icons.phone_android, 'mobile_banking'.tr()),
      _RefundMethod('other', Icons.directions, 'other'.tr()),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'refund_method'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: methods.map((method) {
            final isSelected = _selectedRefundMethod == method.value;
            return FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(method.icon, size: 16),
                  const SizedBox(width: 4),
                  Text(method.label),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedRefundMethod = method.value;
                  // Clear dependent fields when method changes
                  if (method.value != 'mobile_banking') {
                    _selectedMobileBankingProvider = null;
                  }
                  if (method.value != 'other') {
                    _selectedBank = null;
                  }
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor:
                  _getMethodColor(method.value).withValues(alpha: 0.1),
              checkmarkColor: _getMethodColor(method.value),
              labelStyle: AppTextStyles.body.copyWith(
                color: isSelected
                    ? _getMethodColor(method.value)
                    : AppColors.grey800,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _getMethodColor(String method) {
    switch (method) {
      case 'cash':
        return AppColors.success;
      case 'mobile_banking':
        return AppColors.info;
      case 'other':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  Widget _buildDynamicFields() {
    switch (_selectedRefundMethod) {
      case 'mobile_banking':
        return _buildMobileBankingFields();
      case 'other':
        return _buildOtherFields();
      default: // cash
        return _buildCashFields();
    }
  }

  Widget _buildCashFields() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.info, color: AppColors.success, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'cash_refund_instruction'.tr(),
              style: AppTextStyles.caption.copyWith(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBankingFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_provider'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _mobileBankingProviders.map((provider) {
            final isSelected = _selectedMobileBankingProvider == provider;
            return FilterChip(
              label: Text(provider),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedMobileBankingProvider = provider;
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor: AppColors.info.withValues(alpha: 0.1),
              checkmarkColor: AppColors.info,
              labelStyle: AppTextStyles.body.copyWith(
                color: isSelected ? AppColors.info : AppColors.grey800,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _transactionIdController,
          decoration: InputDecoration(
            labelText: 'refund_transaction_id'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'enter_refund_transaction_id'.tr(),
          ),
          validator: (value) {
            if (_selectedRefundMethod == 'mobile_banking' &&
                (value == null || value.isEmpty)) {
              return 'refund_transaction_id_required'.tr();
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildOtherFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _otherNameController,
          decoration: InputDecoration(
            labelText: 'other'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'other'.tr(),
          ),
          validator: (value) {
            if (_selectedRefundMethod == 'other' &&
                (value == null || value.isEmpty)) {
              return 'payment_details_is_required'.tr();
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _transactionIdController,
          decoration: InputDecoration(
            labelText: 'transaction_id'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'enter_transaction_id'.tr(),
          ),
          validator: (value) {
            if (_selectedRefundMethod == 'other' &&
                (value == null || value.isEmpty)) {
              return 'transaction_id_required'.tr();
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesController,
      decoration: InputDecoration(
        labelText: 'refund_notes'.tr(),
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        hintText: 'additional_refund_notes_optional'.tr(),
        alignLabelWithHint: true,
      ),
      maxLines: 3,
      textAlignVertical: TextAlignVertical.top,
    );
  }

  void _validateAndSubmit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    String? methodError;
    switch (_selectedRefundMethod) {
      case 'mobile_banking':
        if (_selectedMobileBankingProvider == null) {
          methodError = 'mobile_banking_provider_required'.tr();
        }
      //   break;
      // case 'other':
      //   if (_otherNameController.value.text == null) {
      //     methodError = 'other_methos details are required'.tr();
      //   }
      case 'other':
        if (_otherNameController.text.isEmpty) {
          methodError = 'other_method_details_required'.tr();
        }
        break;
    }

    if (methodError != null) {
      SmartDialog.showToast(methodError);
      return;
    }

    if (_selectedRefundReason == null) {
      SmartDialog.showToast('refund_reason_required'.tr());
      return;
    }

    _submitRefund();
  }

  void _submitRefund() {
    final refundData = {
      'refund_amount': double.parse(_amountController.text),
      'refund_method': _selectedRefundMethod,
      'reason': _selectedRefundReason,
      'bank_name': _selectedBank ?? _selectedMobileBankingProvider,
      'transaction_id': _transactionIdController.text.isNotEmpty
          ? _transactionIdController.text
          : null,
      'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
      'appointment_id': widget.appointment.id,
    };

    SmartDialog.dismiss(result: refundData);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _transactionIdController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}

class _RefundMethod {
  final String value;
  final IconData icon;
  final String label;

  const _RefundMethod(this.value, this.icon, this.label);
}
