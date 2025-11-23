// lib/shared/widgets/appointments/payment_dialog.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';

class PaymentDialog extends StatefulWidget {
  final Appointment appointment;

  const PaymentDialog({super.key, required this.appointment});

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _transactionIdController = TextEditingController();
  final _notesController = TextEditingController();
  final _policyNumberController = TextEditingController();
  final _insuranceAmountController = TextEditingController();
  final _otherPaymentNameController = TextEditingController();

  // Payment method states
  String _selectedPaymentCategory = 'cash';
  String? _selectedMobileBankingProvider;
  String? _selectedInsuranceProvider;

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

  // Insurance providers in Sudan
  final List<String> _insuranceProviders = [
    'Al Baraka Insurance',
    'Al Sagr Insurance',
    'Arab Sudanese Insurance',
    'Blue Nile Insurance',
    'General Insurance',
    'Islamic Insurance',
    'National Reinsurance',
    'Nile Takaful',
    'Sahara Insurance',
    'Sudanese Insurance',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.appointment.serviceFee.toStringAsFixed(2);
    _insuranceAmountController.text =
        widget.appointment.serviceFee.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.payment, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('process_payment'.tr()),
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
                _buildPatientInfo(),
                const SizedBox(height: 20),
                _buildAmountField(),
                const SizedBox(height: 20),
                _buildPaymentCategoryChips(),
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
          child: Text('process_payment'.tr()),
        ),
      ],
    );
  }

  Widget _buildPatientInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'payment_for'.tr(),
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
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
        ],
      ),
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      decoration: InputDecoration(
        labelText: 'amount'.tr(),
        prefixText: 'SDG ',
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'amount_required'.tr();
        }
        final amount = double.tryParse(value);
        if (amount == null || amount <= 0) {
          return 'valid_amount_required'.tr();
        }
        if (amount > widget.appointment.serviceFee) {
          return 'amount_cannot_exceed_service_fee'.tr();
        }
        return null;
      },
    );
  }

  Widget _buildPaymentCategoryChips() {
    final categories = [
      _PaymentCategory('cash', Icons.money, 'cash'.tr()),
      _PaymentCategory(
          'mobile_banking', Icons.phone_android, 'mobile_banking'.tr()),
      _PaymentCategory('insurance', Icons.medical_services, 'insurance'.tr()),
      _PaymentCategory('other', Icons.open_with_outlined, 'other'.tr()),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'payment_method'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories.map((category) {
            final isSelected = _selectedPaymentCategory == category.value;
            return FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(category.icon, size: 16),
                  const SizedBox(width: 4),
                  Text(category.label),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedPaymentCategory = category.value;
                  // Clear dependent fields when category changes
                  if (category.value != 'mobile_banking') {
                    _selectedMobileBankingProvider = null;
                  }
                  if (category.value != 'insurance') {
                    _selectedInsuranceProvider = null;
                  }
                  if (category.value != 'other') {
                    _otherPaymentNameController.clear();
                  }
                });
              },
              backgroundColor: Colors.grey[100],
              selectedColor:
                  _getCategoryColor(category.value).withValues(alpha: 0.1),
              checkmarkColor: _getCategoryColor(category.value),
              labelStyle: AppTextStyles.body.copyWith(
                color: isSelected
                    ? _getCategoryColor(category.value)
                    : AppColors.grey800,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'cash':
        return AppColors.success;
      case 'mobile_banking':
        return AppColors.info;
      case 'insurance':
        return AppColors.warning;
      case 'other':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  Widget _buildDynamicFields() {
    switch (_selectedPaymentCategory) {
      case 'mobile_banking':
        return _buildMobileBankingFields();
      case 'insurance':
        return _buildInsuranceFields();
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
              'cash_payment_instruction'.tr(),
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
            labelText: 'transaction_id'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'enter_transaction_id'.tr(),
          ),
          validator: (value) {
            if (_selectedPaymentCategory == 'mobile_banking' &&
                (value == null ||
                    _selectedMobileBankingProvider==null ||
                    value.isEmpty ||
                    _transactionIdController.value.text.length <= 10)) {
              return 'transaction_id_required'.tr();
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildInsuranceFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'insurance_provider'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _insuranceProviders.map((provider) {
            final isSelected = _selectedInsuranceProvider == provider;
            return FilterChip(
              label: Text(provider),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedInsuranceProvider = provider;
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
        const SizedBox(height: 16),
        TextFormField(
          controller: _policyNumberController,
          decoration: InputDecoration(
            labelText: 'policy_number'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'enter_policy_number'.tr(),
          ),
          validator: (value) {
            if (_selectedPaymentCategory == 'insurance' &&
                (value == null || value.isEmpty)) {
              return 'policy_number_required'.tr();
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _insuranceAmountController,
          decoration: InputDecoration(
            labelText: 'insurance_amount'.tr(),
            prefixText: 'SDG ',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          validator: (value) {
            if (_selectedPaymentCategory == 'insurance' &&
                (value == null || value.isEmpty)) {
              return 'insurance_amount_required'.tr();
            }
            final amount = double.tryParse(value ?? '');
            if (amount != null && amount > widget.appointment.serviceFee) {
              return 'insurance_amount_cannot_exceed_service_fee'.tr();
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
          controller: _otherPaymentNameController,
          decoration: InputDecoration(
            labelText: 'payment_method_name'.tr(),
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
            hintText: 'enter_payment_method_name'.tr(),
          ),
          validator: (value) {
            if (_selectedPaymentCategory == 'other' &&
                (value == null || value.isEmpty)) {
              return 'payment_method_name_required'.tr();
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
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
            if (_selectedPaymentCategory == 'other' &&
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
        labelText: 'notes'.tr(),
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        hintText: 'additional_notes_optional'.tr(),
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

    String? categoryError;
    switch (_selectedPaymentCategory) {
      case 'mobile_banking':
        if (_selectedMobileBankingProvider == null) {
          categoryError = 'mobile_banking_provider_required'.tr();
        }
        break;
      case 'insurance':
        if (_selectedInsuranceProvider == null) {
          categoryError = 'insurance_provider_required'.tr();
        }
        break;
    }

    if (categoryError != null) {
      SmartDialog.showToast(categoryError);
      return;
    }

    _submitPayment();
  }

  void _submitPayment() {
    final paymentData = {
      'amount': double.parse(_amountController.text),
      'payment_method': _selectedPaymentCategory, // Use the base category only
      'bank_name': _selectedMobileBankingProvider,
      'insurance_provider': _selectedInsuranceProvider,
      'policy_number': _policyNumberController.text.isNotEmpty
          ? _policyNumberController.text
          : null,
      'insurance_amount': _selectedPaymentCategory == 'insurance'
          ? double.parse(_insuranceAmountController.text)
          : null,
      'transaction_id': _transactionIdController.text.isNotEmpty
          ? _transactionIdController.text
          : null,
      'payment_method_name': _otherPaymentNameController.text.isNotEmpty
          ? _otherPaymentNameController.text
          : null,
      'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
      'transaction_date': DateTime.now().toIso8601String(),
    };

    SmartDialog.dismiss(result: paymentData);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _transactionIdController.dispose();
    _notesController.dispose();
    _policyNumberController.dispose();
    _insuranceAmountController.dispose();
    _otherPaymentNameController.dispose();
    super.dispose();
  }
}

class _PaymentCategory {
  final String value;
  final IconData icon;
  final String label;

  const _PaymentCategory(this.value, this.icon, this.label);
}
