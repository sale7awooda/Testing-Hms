// ignore_for_file: unused_element

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/app/theme.dart';


// Dialog Widgets
class BillDetailsDialog extends StatelessWidget {
  final Bill bill;
  final bool canProcessPayment;
  final bool canProcessRefund;
  final bool canEditBills;
  final VoidCallback onRefresh;

  const BillDetailsDialog({
    super.key,
    required this.bill,
    required this.canProcessPayment,
    required this.canProcessRefund,
    required this.canEditBills,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.receipt, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('bill_details'.tr()),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('bill_number'.tr(), bill.billNumber),
              _buildDetailRow('patient'.tr(), bill.patientName ?? ''),
              _buildDetailRow(
                  'total_amount'.tr(), '${bill.totalAmount} SDG'),
              _buildDetailRow('paid_amount'.tr(), '${bill.paidAmount} SDG'),
              _buildDetailRow('balance'.tr(), '${bill.balanceAmount} SDG'),
              _buildDetailRow('payment_status'.tr(), bill.statusDisplay),
              _buildDetailRow(
                  'payment_method'.tr(), bill.paymentMethod.toString().tr()),
              if (bill.paymentDate != null)
                _buildDetailRow('payment_date'.tr(),
                    '${bill.paymentDate!.day}/${bill.paymentDate!.month}/${bill.paymentDate!.year}'),
              if (bill.notes != null && bill.notes!.isNotEmpty)
                _buildDetailRow('notes'.tr(), bill.notes!),
              if (bill.items != null && bill.items!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('bill_items'.tr(),
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w600)),
                ...bill.items!.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(item.serviceName)),
                          Text('${item.quantity} x ${item.unitPrice} SDG'),
                          const SizedBox(width: 16),
                          Text('${item.totalPrice} SDG',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
              ],
            ],
          ),
        ),
      ),
      actions: _buildActions(context),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    final actions = <Widget>[
      TextButton(
        onPressed: () => SmartDialog.dismiss(),
        child: Text('close'.tr()),
      ),
    ];

    if (canProcessPayment && bill.canProcessPayment) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showPaymentDialog(context);
          },
          child: Text('process_payment'.tr()),
        ),
      );
    }

    if (canProcessRefund && bill.canProcessRefund) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showRefundDialog(context);
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: Text('process_refund'.tr()),
        ),
      );
    }

    if (canEditBills) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showEditBillDialog(context);
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
          child: Text('edit_bill'.tr()),
        ),
      );
    }

    return actions;
  }

  void _showPaymentDialog(BuildContext context) {
    SmartDialog.show(
      builder: (context) => PaymentDialog(
        bill: bill,
        onPaymentProcessed: onRefresh,
      ),
    );
  }

  void _showRefundDialog(BuildContext context) {
    SmartDialog.show(
      builder: (context) => RefundDialog(
        bill: bill,
        onRefundProcessed: onRefresh,
      ),
    );
  }

  void _showEditBillDialog(BuildContext context) {
    SmartDialog.show(
      builder: (context) => EditBillDialog(
        bill: bill,
        onBillUpdated: onRefresh,
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class AppointmentActionDialog extends ConsumerWidget {
  final Appointment appointment;
  final VoidCallback onRefresh;

  const AppointmentActionDialog({
    super.key,
    required this.appointment,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(_getAppointmentIcon(appointment.type), color: AppColors.primary),
          const SizedBox(width: 8),
          Text('appointment_actions'.tr()),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.payment, color: AppColors.success),
              title: Text('process_payment'.tr()),
              subtitle: Text('process_complete_payment'.tr()),
              onTap: () {
                SmartDialog.dismiss();
                _showCompletePaymentDialog(context, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility, color: AppColors.info),
              title: Text('view_details'.tr()),
              subtitle: Text('view_appointment_details'.tr()),
              onTap: () {
                SmartDialog.dismiss();
                _showAppointmentDetails(context,ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: AppColors.error),
              title: Text('cancel_appointment'.tr()),
              subtitle: Text('cancel_this_appointment'.tr()),
              onTap: () {
                SmartDialog.dismiss();
                _showCancelAppointmentDialog(context);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('cancel'.tr()),
        ),
      ],
    );
  }

  void _showCompletePaymentDialog(BuildContext context, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => CompletePaymentDialog(
        appointment: appointment,
        onPaymentProcessed: onRefresh,
      ),
    );
  }

  void _showAppointmentDetails(BuildContext context,WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => AlertDialog(
        title: Text('appointment_details'.tr()),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('patient'.tr(), appointment.patientName),
                _buildDetailRow(
                    'medical_staff'.tr(), appointment.medicalStaffName),
                _buildDetailRow('type'.tr(), appointment.typeDisplay),
                _buildDetailRow(
                    'service_type'.tr(), appointment.serviceType ?? 'N/A'),
                _buildDetailRow('status'.tr(), appointment.statusDisplay),
                _buildDetailRow(
                    'service_fee'.tr(), '${appointment.serviceFee} SDG'),
                if (appointment.reason.isNotEmpty)
                  _buildDetailRow('reason'.tr(), appointment.reason),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('close'.tr()),
          ),
          FilledButton(
            onPressed: () {
              SmartDialog.dismiss();
              _showCompletePaymentDialog(context, ref);
            },
            child: Text('process_payment'.tr()),
          ),
        ],
      ),
    );
  }

  void _showCancelAppointmentDialog(BuildContext context) {
    SmartDialog.show(
      builder: (context) => CancelAppointmentDialog(
        appointment: appointment,
        onAppointmentCancelled: onRefresh,
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  IconData _getAppointmentIcon(String type) {
    switch (type) {
      case 'consultation':
        return Icons.medical_services;
      case 'emergency':
        return Icons.emergency;
      case 'nurse_service':
        return Icons.medical_information;
      case 'checkup':
        return Icons.monitor_heart;
      default:
        return Icons.calendar_today;
    }
  }
}

// Payment Dialog
class CompletePaymentDialog extends ConsumerStatefulWidget {
  final Appointment appointment;
  final VoidCallback onPaymentProcessed;

  const CompletePaymentDialog({
    super.key,
    required this.appointment,
    required this.onPaymentProcessed,
  });

  @override
  ConsumerState<CompletePaymentDialog> createState() =>
      _CompletePaymentDialogState();
}

class _CompletePaymentDialogState extends ConsumerState<CompletePaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _transactionIdController = TextEditingController();
  final _notesController = TextEditingController();
  final _bankNameController = TextEditingController();
  
  // Insurance fields
  final _insuranceProviderController = TextEditingController();
  final _policyNumberController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _claimNumberController = TextEditingController();

  String _selectedPaymentMethod = 'cash';
  String? _selectedMobileBankingApp;
  String? _selectedInsuranceProvider;
  DateTime _transactionDate = DateTime.now();
  double _serviceFee = 0.0;
  bool _isProcessing = false;

  final List<PaymentMethod> _paymentMethods = [
    PaymentMethod(
      id: 'cash',
      name: 'cash',
      icon: Icons.money_rounded,
      color: AppColors.success,
      description: 'cash_payment_description',
      fields: [
        PaymentField(type: FieldType.amount, required: true),
        PaymentField(type: FieldType.notes, required: false),
        PaymentField(type: FieldType.date, required: true),
      ],
    ),
    PaymentMethod(
      id: 'mobile_banking',
      name: 'mobile_banking',
      icon: Icons.phone_iphone_rounded,
      color: AppColors.info,
      description: 'mobile_banking_description',
      fields: [
        PaymentField(type: FieldType.amount, required: true),
        PaymentField(type: FieldType.mobileApp, required: true),
        PaymentField(type: FieldType.transactionId, required: true),
        PaymentField(type: FieldType.notes, required: false),
        PaymentField(type: FieldType.date, required: true),
      ],
    ),
    PaymentMethod(
      id: 'insurance',
      name: 'insurance',
      icon: Icons.medical_services_rounded,
      color: AppColors.secondary,
      description: 'insurance_payment_description',
      fields: [
        PaymentField(type: FieldType.amount, required: true),
        PaymentField(type: FieldType.insuranceProvider, required: true),
        PaymentField(type: FieldType.policyNumber, required: true),
        PaymentField(type: FieldType.claimNumber, required: true),
        PaymentField(type: FieldType.expiryDate, required: true),
        PaymentField(type: FieldType.notes, required: false),
        PaymentField(type: FieldType.date, required: true),
      ],
    ),
    PaymentMethod(
      id: 'card',
      name: 'card',
      icon: Icons.credit_card_rounded,
      color: AppColors.warning,
      description: 'card_payment_description',
      fields: [
        PaymentField(type: FieldType.amount, required: true),
        PaymentField(type: FieldType.transactionId, required: true),
        PaymentField(type: FieldType.notes, required: false),
        PaymentField(type: FieldType.date, required: true),
      ],
    ),
  ];

  final List<String> _mobileBankingApps = [
    'Bankak',
    'Ocash',
    'Fawry',
    'Sahil',
    'My Cashi',
    'Other'
  ];

  final List<String> _insuranceProviders = [
    'Prime Health Insurance',
    'National Health Insurance',
    'Blue Nile Insurance',
    'Sahara Insurance',
    'Al Baraka Insurance',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _serviceFee = widget.appointment.serviceFee;
    _amountController.text = _serviceFee.toStringAsFixed(2);
  }

  PaymentMethod get _currentPaymentMethod => _paymentMethods.firstWhere(
        (method) => method.id == _selectedPaymentMethod,
      );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 550,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppBorderRadius.borderRadiusXL,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: _isProcessing 
            ? _buildProcessingState()
            : Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    _buildHeader(),
                    // Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Appointment Summary
                            _buildAppointmentSummary(),
                            const SizedBox(height: 24),
                            // Payment Method Selection
                            _buildPaymentMethodSection(),
                            const SizedBox(height: 20),
                            // Dynamic Fields
                            ..._buildDynamicFields(),
                          ],
                        ),
                      ),
                    ),
                    // Actions
                    _buildActionButtons(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildProcessingState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            strokeWidth: 3,
          ),
          const SizedBox(height: 20),
          Text(
            'processing_payment'.tr(),
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'please_wait'.tr(),
            style: AppTextStyles.body.copyWith(
              color: AppColors.grey600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(16),
        ),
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
              Icons.payment_rounded,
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
                  'process_payment'.tr(),
                  style: AppTextStyles.heading3.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'complete_payment_for_appointment'.tr(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentSummary() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(color: AppColors.grey200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_today_rounded, 
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'appointment_summary'.tr(),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('patient'.tr(), widget.appointment.patientName),
            _buildSummaryRow('service'.tr(), widget.appointment.typeDisplay),
            _buildSummaryRow('staff'.tr(), widget.appointment.medicalStaffName),
            const Divider(height: 24),
            _buildSummaryRow(
              'service_fee'.tr(),
              '${_serviceFee.toStringAsFixed(2)} SDG',
              isAmount: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_payment_method'.tr(),
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.grey800,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'choose_payment_method_description'.tr(),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.grey600,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _paymentMethods.map((method) {
            final isSelected = _selectedPaymentMethod == method.id;
            return _buildPaymentMethodChip(method, isSelected);
          }).toList(),
        ),
        if (_currentPaymentMethod.description != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _currentPaymentMethod.color.withValues(alpha: 0.05),
              borderRadius: AppBorderRadius.borderRadiusMD,
              border: Border.all(
                color: _currentPaymentMethod.color.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: _currentPaymentMethod.color,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentPaymentMethod.description!.tr(),
                    style: AppTextStyles.caption.copyWith(
                      color: _currentPaymentMethod.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentMethodChip(PaymentMethod method, bool isSelected) {
    return FilterChip(
      selected: isSelected,
      label: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(method.icon, 
                size: 18, 
                color: isSelected ? Colors.white : method.color),
            const SizedBox(width: 8),
            Text(
              method.name.tr(),
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : method.color,
              ),
            ),
          ],
        ),
      ),
      selectedColor: method.color,
      checkmarkColor: Colors.white,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedPaymentMethod = method.id;
            _clearDynamicFields();
          });
        }
      },
      backgroundColor: method.color.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
        side: BorderSide(
          color: isSelected ? method.color : method.color.withValues(alpha: 0.3),
          width: isSelected ? 2 : 1,
        ),
      ),
      elevation: 2,
      shadowColor: method.color.withValues(alpha: 0.2),
    );
  }

  List<Widget> _buildDynamicFields() {
    final fields = <Widget>[];
    
    for (final field in _currentPaymentMethod.fields) {
      fields.add(_buildFieldByType(field));
      fields.add(const SizedBox(height: 16));
    }
    
    return fields;
  }

  Widget _buildFieldByType(PaymentField field) {
    switch (field.type) {
      case FieldType.amount:
        return _buildAmountField(field.required);
      case FieldType.mobileApp:
        return _buildMobileBankingAppField(field.required);
      case FieldType.insuranceProvider:
        return _buildInsuranceProviderField(field.required);
      case FieldType.policyNumber:
        return _buildPolicyNumberField(field.required);
      case FieldType.claimNumber:
        return _buildClaimNumberField(field.required);
      case FieldType.expiryDate:
        return _buildExpiryDateField(field.required);
      case FieldType.transactionId:
        return _buildTransactionIdField(field.required);
      case FieldType.notes:
        return _buildNotesField(field.required);
      case FieldType.date:
        return _buildTransactionDateField(field.required);
    }
  }

  Widget _buildAmountField(bool required) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${'amount'.tr()}${required ? ' *' : ''}',
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.grey800,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            hintText: 'enter_amount'.tr(),
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.attach_money_rounded),
            suffixText: 'SDG',
            filled: true,
            fillColor: AppColors.grey50,
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'amount_required'.tr();
            }
            final amount = double.tryParse(value);
            if (amount == null) {
              return 'valid_amount_required'.tr();
            }
            if (amount > _serviceFee) {
              return 'amount_cannot_exceed_service_fee'.tr();
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildMobileBankingAppField(bool required) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${'mobile_banking_app'.tr()}${required ? ' *' : ''}',
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.grey800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _mobileBankingApps.map((app) {
            final isSelected = _selectedMobileBankingApp == app;
            return FilterChip(
              selected: isSelected,
              label: Text(
                app,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.info,
                ),
              ),
              onSelected: (selected) {
                setState(() {
                  _selectedMobileBankingApp = selected ? app : null;
                });
              },
              selectedColor: AppColors.info,
              checkmarkColor: Colors.white,
              backgroundColor: AppColors.info.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: AppBorderRadius.borderRadiusMD,
                side: BorderSide(
                  color: isSelected ? AppColors.info : AppColors.info.withValues(alpha: 0.3),
                ),
              ),
            );
          }).toList(),
        ),
        if (required && _selectedMobileBankingApp == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'mobile_app_required'.tr(),
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildInsuranceProviderField(bool required) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${'insurance_provider'.tr()}${required ? ' *' : ''}',
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.grey800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _insuranceProviders.map((provider) {
            final isSelected = _selectedInsuranceProvider == provider;
            return FilterChip(
              selected: isSelected,
              label: Text(
                provider,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.secondary,
                ),
              ),
              onSelected: (selected) {
                setState(() {
                  _selectedInsuranceProvider = selected ? provider : null;
                  _insuranceProviderController.text = provider;
                });
              },
              selectedColor: AppColors.secondary,
              checkmarkColor: Colors.white,
              backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: AppBorderRadius.borderRadiusMD,
                side: BorderSide(
                  color: isSelected ? AppColors.secondary : AppColors.secondary.withValues(alpha: 0.3),
                ),
              ),
            );
          }).toList(),
        ),
        if (required && _selectedInsuranceProvider == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'insurance_provider_required'.tr(),
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPolicyNumberField(bool required) {
    return TextFormField(
      controller: _policyNumberController,
      decoration: InputDecoration(
        labelText: '${'policy_number'.tr()}${required ? ' *' : ''}',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.numbers_rounded),
        filled: true,
        fillColor: AppColors.grey50,
      ),
      validator: required ? (value) {
        if (value == null || value.isEmpty) {
          return 'policy_number_required'.tr();
        }
        return null;
      } : null,
    );
  }

  Widget _buildClaimNumberField(bool required) {
    return TextFormField(
      controller: _claimNumberController,
      decoration: InputDecoration(
        labelText: '${'claim_number'.tr()}${required ? ' *' : ''}',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.receipt_long_rounded),
        filled: true,
        fillColor: AppColors.grey50,
      ),
      validator: required ? (value) {
        if (value == null || value.isEmpty) {
          return 'claim_number_required'.tr();
        }
        return null;
      } : null,
    );
  }

  Widget _buildExpiryDateField(bool required) {
    return InkWell(
      onTap: () => _selectExpiryDate(),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: '${'expiry_date'.tr()}${required ? ' *' : ''}',
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(Icons.calendar_today_rounded),
          filled: true,
          fillColor: AppColors.grey50,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _expiryDateController.text.isEmpty 
                ? 'select_expiry_date'.tr() 
                : _expiryDateController.text,
              style: _expiryDateController.text.isEmpty
                ? AppTextStyles.body.copyWith(color: AppColors.grey400)
                : AppTextStyles.body,
            ),
            const Icon(Icons.arrow_drop_down_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionIdField(bool required) {
    return TextFormField(
      controller: _transactionIdController,
      decoration: InputDecoration(
        labelText: '${'transaction_id'.tr()}${required ? ' *' : ''}',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.confirmation_number_rounded),
        filled: true,
        fillColor: AppColors.grey50,
      ),
      validator: required ? (value) {
        if (value == null || value.isEmpty) {
          return 'transaction_id_required'.tr();
        }
        return null;
      } : null,
    );
  }

  Widget _buildTransactionDateField(bool required) {
    return InkWell(
      onTap: () => _selectTransactionDate(),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: '${'transaction_date'.tr()}${required ? ' *' : ''}',
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(Icons.calendar_today_rounded),
          filled: true,
          fillColor: AppColors.grey50,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_formatDate(_transactionDate)),
            const Icon(Icons.arrow_drop_down_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesField(bool required) {
    return TextFormField(
      controller: _notesController,
      decoration: InputDecoration(
        labelText: '${'notes'.tr()}${required ? ' *' : ''}',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.notes_rounded),
        filled: true,
        fillColor: AppColors.grey50,
      ),
      maxLines: 3,
      validator: required ? (value) {
        if (value == null || value.isEmpty) {
          return 'notes_required'.tr();
        }
        return null;
      } : null,
    );
  }

  Widget _buildActionButtons() {
    return Container(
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
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('cancel'.tr()),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: _processPayment,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.payment_rounded, size: 18),
                const SizedBox(width: 8),
                Text('process_payment'.tr()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isAmount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.grey600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(
                fontWeight: isAmount ? FontWeight.w600 : FontWeight.normal,
                color: isAmount ? AppColors.success : AppColors.grey800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectTransactionDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _transactionDate) {
      setState(() {
        _transactionDate = picked;
      });
    }
  }

  Future<void> _selectExpiryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        _expiryDateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  void _clearDynamicFields() {
    _referenceController.clear();
    _transactionIdController.clear();
    _bankNameController.clear();
    _insuranceProviderController.clear();
    _policyNumberController.clear();
    _expiryDateController.clear();
    _claimNumberController.clear();
    _notesController.clear();
    _selectedMobileBankingApp = null;
    _selectedInsuranceProvider = null;
  }

  void _processPayment() async {
    // Validate required chip selections
    if (_selectedPaymentMethod == 'mobile_banking' && _selectedMobileBankingApp == null) {
      SmartDialog.showToast('mobile_app_required'.tr());
      return;
    }

    if (_selectedPaymentMethod == 'insurance' && _selectedInsuranceProvider == null) {
      SmartDialog.showToast('insurance_provider_required'.tr());
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() {
        _isProcessing = true;
      });

      try {
        final amount = double.parse(_amountController.text);

        if (amount < _serviceFee) {
          SmartDialog.showToast('complete_amount_required'.tr());
          setState(() {
            _isProcessing = false;
          });
          return;
        }

        // Prepare payment data based on selected method
        final paymentData = _preparePaymentData(amount);

        // First generate bill from appointment
        final billResult = await ref
            .read(billingProvider.notifier)
            .generateBillFromAppointment(int.parse(widget.appointment.id));

        if (billResult.isSuccess) {
          // Then process payment for the generated bill
          final bill = billResult.data!;
          final paymentResult = await ref
              .read(billingProvider.notifier)
              .processPayment(bill.id, paymentData);

          if (paymentResult.isSuccess) {
            SmartDialog.showToast('payment_processed_successfully'.tr());
            SmartDialog.dismiss();
            widget.onPaymentProcessed();
          } else {
            SmartDialog.showToast(paymentResult.error);
          }
        } else {
          SmartDialog.showToast(billResult.error);
        }
      } catch (error) {
        SmartDialog.showToast('error_processing_payment'.tr());
      } finally {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
      }
    }
  }

  Map<String, dynamic> _preparePaymentData(double amount) {
    final baseData = {
      'amount': amount,
      'payment_method': _selectedPaymentMethod,
      'transaction_date': _transactionDate.toIso8601String(),
      'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
    };

    // Add method-specific fields
    switch (_selectedPaymentMethod) {
      case 'mobile_banking':
        baseData['bank_name'] = _selectedMobileBankingApp;
        baseData['transaction_id'] = _transactionIdController.text;
        break;
      case 'insurance':
        baseData['claim_number'] = _claimNumberController.text;
        baseData['insurance_provider'] = _insuranceProviderController.text;
        baseData['policy_number'] = _policyNumberController.text;
        baseData['expiry_date'] = _expiryDateController.text;
        break;
      case 'card':
        baseData['transaction_id'] = _transactionIdController.text;
        break;
    }

    return baseData;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _transactionIdController.dispose();
    _notesController.dispose();
    _bankNameController.dispose();
    _insuranceProviderController.dispose();
    _policyNumberController.dispose();
    _expiryDateController.dispose();
    _claimNumberController.dispose();
    super.dispose();
  }
}

// Cancel Appointment Dialog
class CancelAppointmentDialog extends ConsumerStatefulWidget {
  final Appointment appointment;
  final VoidCallback onAppointmentCancelled;

  const CancelAppointmentDialog({
    super.key,
    required this.appointment,
    required this.onAppointmentCancelled,
  });

  @override
  ConsumerState<CancelAppointmentDialog> createState() =>
      _CancelAppointmentDialogState();
}

class _CancelAppointmentDialogState
    extends ConsumerState<CancelAppointmentDialog> {
  final _reasonController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.cancel, color: AppColors.error),
          const SizedBox(width: 8),
          Text('cancel_appointment'.tr()),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('cancel_appointment_confirmation'.tr()),
            const SizedBox(height: 16),
            TextFormField(
              controller: _reasonController,
              decoration: InputDecoration(
                labelText: 'cancellation_reason'.tr(),
                border: const OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'reason_required'.tr();
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('keep_appointment'.tr()),
        ),
        FilledButton(
          onPressed: _cancelAppointment,
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: Text('cancel_appointment'.tr()),
        ),
      ],
    );
  }

  void _cancelAppointment() {
    if (_reasonController.text.isEmpty) {
      SmartDialog.showToast('reason_required'.tr());
      return;
    }

    SmartDialog.showLoading(msg: 'cancelling_appointment'.tr());

    // Call API to cancel appointment
    // This would typically be in your appointments provider
    Future.delayed(const Duration(seconds: 1), () {
      SmartDialog.dismiss();
      SmartDialog.showToast('appointment_cancelled'.tr());
      SmartDialog.dismiss();
      widget.onAppointmentCancelled();
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }
}

// Edit Bill Dialog
class EditBillDialog extends ConsumerStatefulWidget {
  final Bill bill;
  final VoidCallback onBillUpdated;

  const EditBillDialog({
    super.key,
    required this.bill,
    required this.onBillUpdated,
  });

  @override
  ConsumerState<EditBillDialog> createState() => _EditBillDialogState();
}

class _EditBillDialogState extends ConsumerState<EditBillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _totalAmountController = TextEditingController();
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _totalAmountController.text = widget.bill.totalAmount.toStringAsFixed(2);
    _discountController.text = widget.bill.discountAmount.toStringAsFixed(2);
    _notesController.text = widget.bill.notes ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.edit, color: AppColors.warning),
          const SizedBox(width: 8),
          Text('edit_bill'.tr()),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _totalAmountController,
                decoration: InputDecoration(
                  labelText: 'total_amount'.tr(),
                  border: const OutlineInputBorder(),
                  suffixText: 'SDG',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'amount_required'.tr();
                  }
                  if (double.tryParse(value) == null) {
                    return 'valid_amount_required'.tr();
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _discountController,
                decoration: InputDecoration(
                  labelText: 'discount_amount'.tr(),
                  border: const OutlineInputBorder(),
                  suffixText: 'SDG',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'notes'.tr(),
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('cancel'.tr()),
        ),
        FilledButton(
          onPressed: _updateBill,
          child: Text('update_bill'.tr()),
        ),
      ],
    );
  }

  void _updateBill() {
    if (_formKey.currentState!.validate()) {
      SmartDialog.showLoading(msg: 'updating_bill'.tr());

      final updateData = {
        'total_amount': double.parse(_totalAmountController.text),
        'discount_amount': double.parse(_discountController.text),
        'notes': _notesController.text,
      };

      ref
          .read(billingProvider.notifier)
          .updateBill(widget.bill.id, updateData)
          .then((result) {
        SmartDialog.dismiss();

        if (result.isSuccess) {
          SmartDialog.showToast('bill_updated_successfully'.tr());
          SmartDialog.dismiss();
          widget.onBillUpdated();
        } else {
          SmartDialog.showToast(result.error);
        }
      });
    }
  }

  @override
  void dispose() {
    _totalAmountController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}

// Manual Bill Dialog
class ManualBillDialog extends ConsumerStatefulWidget {
  final VoidCallback onBillCreated;
  final int? initialPatientId;

  const ManualBillDialog({
    super.key,
    required this.onBillCreated,
    this.initialPatientId,
  });

  @override
  ConsumerState<ManualBillDialog> createState() => _ManualBillDialogState();
}

class _ManualBillDialogState extends ConsumerState<ManualBillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _patientController = TextEditingController();
  final _totalAmountController = TextEditingController();
  final _notesController = TextEditingController();

  int? _selectedPatientId;
  double _totalAmount = 0.0;
  final double _discountAmount = 0.0;
  final List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.initialPatientId;
    if (_selectedPatientId != null) {
      _patientController.text = 'Patient ID: $_selectedPatientId';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('create_manual_bill'.tr()),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _patientController,
                decoration: InputDecoration(
                  labelText: 'patient'.tr(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _searchPatient,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'patient_required'.tr();
                  }
                  return null;
                },
                readOnly: true,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _totalAmountController,
                decoration: InputDecoration(
                  labelText: 'total_amount'.tr(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'amount_required'.tr();
                  }
                  if (double.tryParse(value) == null) {
                    return 'valid_amount_required'.tr();
                  }
                  return null;
                },
                onChanged: (value) {
                  setState(() {
                    _totalAmount = double.tryParse(value) ?? 0.0;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'notes'.tr(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              // Add bill items functionality would go here
              Text('add_bill_items_here'.tr()),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('cancel'.tr()),
        ),
        FilledButton(
          onPressed: _createManualBill,
          child: Text('create_bill'.tr()),
        ),
      ],
    );
  }

  void _searchPatient() {
    // Implementation for patient search
    SmartDialog.showToast('patient_search'.tr());
  }

  void _createManualBill() {
    if (_formKey.currentState!.validate() && _selectedPatientId != null) {
      SmartDialog.showLoading(msg: 'creating_bill'.tr());

      ref
          .read(billingProvider.notifier)
          .createManualBill(
            patientId: _selectedPatientId!,
            items: _items.isNotEmpty
                ? _items
                : [
                    {
                      'service_name': 'Manual Service',
                      'description': 'Manual bill creation',
                      'quantity': 1,
                      'unit_price': _totalAmount,
                      'total_price': _totalAmount,
                    }
                  ],
            totalAmount: _totalAmount,
            discountAmount: _discountAmount,
            notes: _notesController.text,
          )
          .then((result) {
        SmartDialog.dismiss();

        if (result.isSuccess) {
          SmartDialog.showToast('manual_bill_created'.tr());
          SmartDialog.dismiss();
          widget.onBillCreated();
        } else {
          SmartDialog.showToast(result.error);
        }
      });
    }
  }

  @override
  void dispose() {
    _patientController.dispose();
    _totalAmountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}

// Payment Dialog
class PaymentDialog extends StatelessWidget {
  final Bill bill;
  final VoidCallback onPaymentProcessed;

  const PaymentDialog({
    super.key,
    required this.bill,
    required this.onPaymentProcessed,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('process_payment'.tr()),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Payment dialog for ${bill.billNumber}'),
            // Implement payment form here
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('cancel'.tr()),
        ),
        FilledButton(
          onPressed: () {
            // Process payment
            SmartDialog.dismiss();
            onPaymentProcessed();
          },
          child: Text('process_payment'.tr()),
        ),
      ],
    );
  }
}

// Refund Dialog
class RefundDialog extends StatelessWidget {
  final Bill bill;
  final VoidCallback onRefundProcessed;

  const RefundDialog({
    super.key,
    required this.bill,
    required this.onRefundProcessed,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('process_refund'.tr()),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Refund dialog for ${bill.billNumber}'),
            // Implement refund form here
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => SmartDialog.dismiss(),
          child: Text('cancel'.tr()),
        ),
        FilledButton(
          onPressed: () {
            // Process refund
            SmartDialog.dismiss();
            onRefundProcessed();
          },
          child: Text('process_refund'.tr()),
        ),
      ],
    );
  }
}


// Supporting Classes
class PaymentMethod {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final String? description;
  final List<PaymentField> fields;

  PaymentMethod({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.description,
    required this.fields,
  });
}

class PaymentField {
  final FieldType type;
  final bool required;

  PaymentField({
    required this.type,
    required this.required,
  });
}

enum FieldType {
  amount,
  mobileApp,
  insuranceProvider,
  policyNumber,
  claimNumber,
  expiryDate,
  transactionId,
  notes,
  date,
}