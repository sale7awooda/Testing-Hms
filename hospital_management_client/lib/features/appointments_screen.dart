import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:hospital_management_client/shared/widgets/appointments/appointment_booking_dialog.dart';
import 'package:hospital_management_client/shared/widgets/billing/dialogs/payment_dialog.dart';
import 'package:hospital_management_client/shared/widgets/billing/dialogs/refund_dialog.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/shared/widgets/side_menu.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  // ignore: unused_field
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';
  String _selectedDate = '';
  String? _selectedStaffId;
  bool? _hasBill;

  // Get current user role from userProvider
  String? get _currentUserRole => ref.watch(userProvider)?.role;

  // Permission checks
  bool get _canCreateAppointment =>
      _currentUserRole == 'receptionist' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'manager';

  bool get _canEditAppointment =>
      _currentUserRole == 'receptionist' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'manager';

  bool get _canUpdateStatus =>
      _currentUserRole == 'receptionist' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'manager';

  bool get _canGenerateBill =>
      _currentUserRole == 'accountant' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'receptionist';

  bool get _canProcessRefund =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';

  bool get _canCancelWithPayment =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    Future.microtask(() {
      ref.read(appointmentProvider.notifier).loadAppointments();
    });
  }

  void _refreshAppointments() {
    ref.read(appointmentProvider.notifier).loadAppointments(
          status: _selectedStatus.isNotEmpty ? _selectedStatus : null,
          date: _selectedDate.isNotEmpty ? _selectedDate : null,
          medicalStaffId: _selectedStaffId,
          hasBill: _hasBill,
        );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final appointmentState = ref.watch(appointmentProvider);
    final statsAsync = ref.watch(appointmentStatsProvider);

    return Scaffold(
      drawer: isMobile ? const SideMenu() : null,
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Padding(
          padding: _getContentPadding(screenSize.width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isMobile),
              SizedBox(height: _getHeaderSpacing(screenSize.height)),
              statsAsync.when(
                data: (stats) => _buildStatsGrid(stats, isMobile),
                loading: () => _buildStatsShimmer(isMobile),
                error: (error, _) => _buildStatsError(error, isMobile),
              ),
              SizedBox(height: _getGridSpacing(screenSize.height)),
              Expanded(
                child: _buildContent(context, isMobile, appointmentState),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: (_canCreateAppointment)
          ? FloatingActionButton.extended(
              onPressed: () => _showAppointmentForm(context, null),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              icon: const Icon(Icons.add),
              label: Text('book_appointment').tr(),
            )
          : null,
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Row(
      children: [
        if (isMobile)
          IconButton(
            icon: const Icon(Icons.menu, color: AppColors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        Expanded(
          child: Text(
            'appointments'.tr(),
            style: _getTitleStyle(isMobile),
          ),
        ),
        if (!isMobile) _buildFilters(),
        if (!isMobile)
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.white),
            onPressed: _refreshAppointments,
            tooltip: 'refresh'.tr(),
          ),
      ],
    );
  }

  Widget _buildFilters() {
    return Row(
      children: [
        _buildStatusFilter(),
        const SizedBox(width: 12),
        _buildBillFilter(),
        const SizedBox(width: 12),
        _buildDateFilter(),
      ],
    );
  }

  Widget _buildStatusFilter() {
    final statusOptions = [
      {'value': '', 'label': 'all_statuses'},
      {'value': 'pending', 'label': 'pending'},
      {'value': 'scheduled', 'label': 'scheduled'},
      {'value': 'cancelled', 'label': 'cancelled'},
      {'value': 'refunded', 'label': 'refunded'},
    ];

    return Container(
      width: 180,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedStatus.isEmpty ? null : _selectedStatus,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_statuses'.tr()),
          ),
          items: statusOptions.map((status) {
            return DropdownMenuItem(
              value: status['value']!.isEmpty ? null : status['value'],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(status['label']!.tr()),
              ),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() => _selectedStatus = newValue ?? '');
            _refreshAppointments();
          },
        ),
      ),
    );
  }

  Widget _buildBillFilter() {
    final billOptions = [
      {'value': null, 'label': 'all_bills'},
      {'value': true, 'label': 'has_bill'},
      {'value': false, 'label': 'no_bill'},
    ];

    return Container(
      width: 140,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<bool?>(
          value: _hasBill,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_bills'.tr()),
          ),
          items: billOptions.map((option) {
            return DropdownMenuItem<bool?>(
              value: option['value'] as bool?,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(option['label']!.toString().tr()),
              ),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() => _hasBill = newValue);
            _refreshAppointments();
          },
        ),
      ),
    );
  }

  Widget _buildDateFilter() {
    return Container(
      width: 140,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'date'.tr(),
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.calendar_today, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onTap: () => _selectFilterDate(),
        controller: TextEditingController(text: _selectedDate),
        readOnly: true,
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, bool isMobile, AppointmentState appointmentState) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(5) : const EdgeInsets.all(10),
        child: Column(
          children: [
            if (isMobile) _buildMobileFilters(),
            Expanded(
              child: _buildDataGrid(appointmentState, isMobile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataGrid(AppointmentState appointmentState, bool isMobile) {
    if (appointmentState.isLoading && appointmentState.appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LoadingAnimationWidget.threeRotatingDots(
              color: AppColors.primary,
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              'loading_appointments'.tr(),
              style: AppTextStyles.body.copyWith(color: AppColors.grey600),
            ),
          ],
        ),
      );
    }

    if (appointmentState.appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 64, color: AppColors.grey400),
            const SizedBox(height: 16),
            Text(
              'no_appointments_found'.tr(),
              style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
            ),
            const SizedBox(height: 8),
            Text(
              'try_changing_filters'.tr(),
              style: AppTextStyles.body.copyWith(color: AppColors.grey400),
            ),
          ],
        ),
      );
    }

    final dataSource = AppointmentDataSource(
      appointments: appointmentState.appointments,
      onViewDetails: (appointment) =>
          _showAppointmentDetails(context, appointment),
      canGenerateBill: _canGenerateBill,
      onGenerateBill: (appointment) => _generateBillForAppointment(appointment),
    );

    return SfDataGridTheme(
      data: SfDataGridThemeData(
        headerColor: AppColors.primary.withValues(alpha: 0.1),
        sortIconColor: AppColors.primary,
      ),
      child: SfDataGrid(
        source: dataSource,
        columns: _buildDataGridColumns(isMobile),
        columnWidthMode:
            isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fitByCellValue,
        gridLinesVisibility: GridLinesVisibility.both,
        headerGridLinesVisibility: GridLinesVisibility.both,
        allowSorting: false,
        allowFiltering: false,
        allowEditing: false,
        allowColumnsDragging: false,
        allowColumnsResizing: false,
        allowMultiColumnSorting: false,
        selectionMode: SelectionMode.single,
        onCellTap: (details) {
          if (details.rowColumnIndex.rowIndex > 0) {
            final appointment = appointmentState
                .appointments[details.rowColumnIndex.rowIndex - 1];
            _showAppointmentDetails(context, appointment);
          }
        },
      ),
    );
  }

  List<GridColumn> _buildDataGridColumns(bool isMobile) {
    return [
      GridColumn(
        columnName: 'patient',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: MediaQuery.sizeOf(context).width * .2,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('patient'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'staff',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('medical_staff'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'date',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        width: 90,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('date'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'type',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        width: 100,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('type'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'status',
        width: 95,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('status'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'fee',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('fee'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'billing',
        columnWidthMode: ColumnWidthMode.lastColumnFill,
        minimumWidth: 100,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('billing'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
    ];
  }

  TextStyle _getHeaderTextStyle() {
    return AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
    );
  }

  Future<void> _selectFilterDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isNotEmpty
          ? DateTime.parse(_selectedDate)
          : DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked.toIso8601String().split('T')[0];
      });
      _refreshAppointments();
    }
  }

  void _showAppointmentForm(BuildContext context, Appointment? appointment) {
    showDialog(
      context: context,
      builder: (context) => AppointmentFormDialog(appointment: appointment),
    ).then((_) {
      _refreshAppointments();
      ref.invalidate(appointmentStatsProvider);
    });
  }

  void _showAppointmentDetails(BuildContext context, Appointment appointment) {
    SmartDialog.show(
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.calendar_today, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('appointment_details'.tr()),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('patient'.tr(), appointment.patientName),
              _buildDetailRow('medical_staff'.tr(),
                  '${appointment.medicalStaffName} (${appointment.specialization})'),
              _buildDetailRow('date'.tr(),
                  '${appointment.appointmentDate.day}/${appointment.appointmentDate.month}/${appointment.appointmentDate.year}'),
              appointment.type == 'nurse_service'
                  ? _buildDetailRow(
                      'type'.tr(), appointment.serviceType.toString().tr())
                  : _buildDetailRow('type'.tr(), appointment.type.tr()),
              _buildDetailRow('status'.tr(), appointment.statusDisplay),
              _buildDetailRow('fee'.tr(), '${appointment.serviceFee} SDG'),
              _buildDetailRow(
                  'billing_status'.tr(), appointment.billingStatusDisplay),
              if (appointment.reason.isNotEmpty)
                _buildDetailRow('reason'.tr(), appointment.reason),
            ],
          ),
          actions: _buildDetailsActions(appointment),
        );
      },
    );
  }

  List<Widget> _buildDetailsActions(Appointment appointment) {
    final actions = <Widget>[
      TextButton(
        onPressed: () => SmartDialog.dismiss(),
        child: Text('close'.tr()),
      ),
    ];

    // Edit action - only for pending appointments and users with edit permission
    if (appointment.isPending && _canEditAppointment) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showAppointmentForm(context, appointment);
          },
          child: Text('edit'.tr()),
        ),
      );
    }

    // Process payment action - for pending appointments that require payment
    if (appointment.canProcessPayment && _canGenerateBill) {
      actions.add(
        FilledButton(
          onPressed: () => _processPaymentForAppointment(appointment),
          style: FilledButton.styleFrom(backgroundColor: AppColors.success),
          child: Text('process_payment'.tr()),
        ),
      );
    }

    // Status update actions
    if (_canUpdateStatus) {
      // Cancel action with payment check
      if (appointment.canBeCancelled) {
        final canCancel = appointment.hasBill ? _canCancelWithPayment : true;

        if (canCancel) {
          actions.add(
            FilledButton(
              onPressed: () =>
                  _updateAppointmentStatus(appointment, 'cancelled'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: Text('cancel'.tr()),
            ),
          );
        }
      }
      // Refund action - only for cancelled appointments with payment
      if (appointment.isCancelled && appointment.hasBill && _canProcessRefund) {
        final isRefunded = appointment.status == 'refunded';

        if (!isRefunded) {
          actions.add(
            FilledButton(
              onPressed: () => _processRefundForAppointment(appointment),
              style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
              child: Text('process_refund'.tr()),
            ),
          );
        } else {
          actions.add(
            FilledButton(
              onPressed: null,
              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
              child: Text('refunded'.tr()),
            ),
          );
        }
      }
    }

    return actions;
  }

// Add this new method for payment processing:
  Future<void> _processPaymentForAppointment(Appointment appointment) async {
    final paymentData = await _showPaymentDialog(context, appointment);

    if (paymentData == null) return;

    SmartDialog.showLoading(msg: 'processing_payment'.tr());

    try {
      final result =
          await ref.read(billingProvider.notifier).processAppointmentPayment(
                appointmentId: int.parse(appointment.id),
                paymentData: paymentData,
              );

      SmartDialog.dismiss();

      if (result.isSuccess && mounted) {
        SmartDialog.showToast('payment_processed_successfully'.tr());
        _refreshAppointments();
        ref.invalidate(appointmentStatsProvider);
        ref.invalidate(billingProvider);
        SmartDialog.dismiss(); // Close details dialog
      } else if (mounted) {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('failed_to_process_payment'.tr());
    }
  }

// Add payment dialog method
  Future<Map<String, dynamic>?> _showPaymentDialog(
      BuildContext context, Appointment appointment) async {
    return await SmartDialog.show<Map<String, dynamic>>(
      builder: (context) {
        return PaymentDialog(appointment: appointment);
      },
    );
  }

Future<void> _processRefundForAppointment(Appointment appointment) async {
  try {
    final billId = await _getBillIdForAppointment(appointment);

    if (billId == null) {
      SmartDialog.showToast('no_bill_found_for_refund'.tr());
      return;
    }

    // Additional validation
    if (billId <= 0) {
      SmartDialog.showToast('invalid_bill_id'.tr());
      return;
    }

    debugPrint('Processing refund for Bill ID: $billId (type: ${billId.runtimeType})');

    final refundData = await _showRefundDialog(context, appointment, billId);
    if (refundData == null) return;

    SmartDialog.showLoading(msg: 'processing_refund'.tr());

    final result = await ref.read(billingProvider.notifier).processRefundWithTreasury(
      billId,
      refundData,
    );

    SmartDialog.dismiss();

    if (result.isSuccess && mounted) {
      SmartDialog.showToast('refund_processed_successfully'.tr());
      _refreshAppointments();
      ref.invalidate(appointmentStatsProvider);
      ref.invalidate(billingProvider);
      SmartDialog.dismiss();
    } else if (mounted) {
      SmartDialog.showToast(result.error);
    }
  } catch (e) {
    SmartDialog.dismiss();
    debugPrint('Refund error: $e');
    SmartDialog.showToast('failed_to_process_refund'.tr());
  }
}
  Future<Map<String, dynamic>?> _showRefundDialog(
      BuildContext context, Appointment appointment, int billId) async {
    return await SmartDialog.show<Map<String, dynamic>>(
      builder: (context) {
        return RefundDialog(
          appointment: appointment,
          billId: billId,
        );
      },
    );
  }

Future<int?> _getBillIdForAppointment(Appointment appointment) async {
  try {
    await ref.read(billingProvider.notifier).loadBills();
    final bills = ref.read(billingProvider).bills;

    // Find bill for this appointment
    final bill = bills.firstWhere(
      (bill) {
        // Handle both string and int comparisons safely
        if (bill.appointmentId == null) return false;
        
        final billAppointmentId = bill.appointmentId.toString();
        final appointmentId = appointment.id.toString();
        
        return billAppointmentId == appointmentId;
      },
      orElse: () => Bill(
        id: 0,
        patientId: 0,
        createdById: 0,
        billNumber: '',
        billDate: DateTime.now(),
        dueDate: DateTime.now(),
        totalAmount: 0,
        discountAmount: 0,
        finalAmount: 0,
        paidAmount: 0,
        balanceAmount: 0,
        paymentStatus: '',
        paymentMethod: '',
        insuranceClaimStatus: '',
        insurancePaidAmount: 0,
        refundAmount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    if (bill.id != 0) {
      // Ensure we return an integer
      return bill.id;
        }

    return null;
  } catch (e) {
    debugPrint('Error getting bill ID for appointment: $e');
    return null;
  }
}
  Future<void> _generateBillForAppointment(Appointment appointment) async {
    final confirmed = await _showConfirmationDialog(
      title: 'generate_bill'.tr(),
      message: 'generate_bill_confirmation'.tr(args: [appointment.patientName]),
    );

    if (!confirmed) return;

    SmartDialog.showLoading(msg: 'generating_bill'.tr());

    try {
      // Use the billing provider's generateBillFromAppointment method
      final result = await ref
          .read(billingProvider.notifier)
          .generateBillFromAppointment(int.parse(appointment.id));

      SmartDialog.dismiss();

      if (result.isSuccess) {
        SmartDialog.showToast('bill_generated_successfully'.tr());

        // Refresh appointments and billing data
        _refreshAppointments();
        ref.invalidate(billingProvider);

        // Show success details
        _showBillGenerationSuccess(appointment, result.data!);
      } else {
        SmartDialog.showToast(result.error);
        _showBillGenerationError(result.error);
      }
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('failed_to_generate_bill'.tr());
      _showBillGenerationError(e.toString());
    }
  }

  void _showBillGenerationSuccess(Appointment appointment, Bill bill) {
    SmartDialog.show(
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 8),
              Text('bill_generated'.tr()),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('bill_generated_successfully_for'
                    .tr(args: [appointment.patientName])),
                const SizedBox(height: 16),
                _buildDetailRow('bill_number'.tr(), bill.billNumber),
                _buildDetailRow('patient'.tr(), bill.patientName ?? ''),
                _buildDetailRow('total_amount'.tr(), '${bill.totalAmount} SDG'),
                _buildDetailRow('due_date'.tr(),
                    '${bill.dueDate.day}/${bill.dueDate.month}/${bill.dueDate.year}'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.success),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: AppColors.success, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'bill_ready_for_payment'.tr(),
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.success),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
                _navigateToBillingScreen();
              },
              child: Text('view_bill'.tr()),
            ),
          ],
        );
      },
    );
  }

  void _showBillGenerationError(String error) {
    SmartDialog.show(
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error, color: AppColors.error),
              const SizedBox(width: 8),
              Text('generation_failed'.tr()),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'failed_to_generate_bill_details'.tr(),
                  style: AppTextStyles.body.copyWith(color: AppColors.grey600),
                ),
                const SizedBox(height: 8),
                if (error.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      error,
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.error),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => SmartDialog.dismiss(),
              child: Text('close'.tr()),
            ),
          ],
        );
      },
    );
  }

  void _navigateToBillingScreen() {
    SmartDialog.showToast('navigating_to_billing'.tr());
    // Navigate to billing screen
    // context.pushNamed('billing');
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

  Future<void> _updateAppointmentStatus(
      Appointment appointment, String newStatus) async {
    String confirmationMessage = '';
    String confirmationTitle = '';

    if (newStatus == 'cancelled') {
      confirmationTitle = 'confirm_cancellation'.tr();
      confirmationMessage =
          'cancel_appointment_confirmation'.tr(args: [appointment.patientName]);

      if (appointment.hasBill && !_canCancelWithPayment) {
        SmartDialog.showToast(
            'only_admin_accountant_can_cancel_with_payment'.tr());
        return;
      }
    } else if (newStatus == 'scheduled') {
      confirmationTitle = 'confirm_scheduling'.tr();
      confirmationMessage = 'schedule_appointment_confirmation'
          .tr(args: [appointment.patientName]);
    }

    if (confirmationMessage.isNotEmpty) {
      final confirmed = await _showConfirmationDialog(
        title: confirmationTitle,
        message: confirmationMessage,
      );
      if (!confirmed) return;
    }

    SmartDialog.showLoading(msg: 'updating_status'.tr());

    try {
      final result =
          await ref.read(appointmentProvider.notifier).updateAppointmentStatus(
                appointment.id,
                newStatus,
              );

      SmartDialog.dismiss();

      if (result.isSuccess && mounted) {
        SmartDialog.showToast('Status updated successfully');
        _refreshAppointments();
        ref.invalidate(appointmentStatsProvider);
        SmartDialog.dismiss();
      } else if (mounted) {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('Failed to update status');
    }
  }

  Future<bool> _showConfirmationDialog(
      {required String title, required String message}) async {
    bool? result = await SmartDialog.show<bool>(
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => SmartDialog.dismiss(result: false),
              child: Text('cancel'.tr()),
            ),
            FilledButton(
              onPressed: () => SmartDialog.dismiss(result: true),
              child: Text('confirm'.tr()),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  // Responsive helper methods
  EdgeInsets _getContentPadding(double screenWidth) {
    if (screenWidth < 480) return const EdgeInsets.all(5);
    if (screenWidth < 600) return const EdgeInsets.all(6);
    if (screenWidth < 1024) return const EdgeInsets.all(10);
    return const EdgeInsets.all(24);
  }

  double _getHeaderSpacing(double screenHeight) {
    if (screenHeight < 600) return 8;
    if (screenHeight < 900) return 12;
    return 16;
  }

  double _getGridSpacing(double screenHeight) {
    if (screenHeight < 600) return 8;
    return 12;
  }

  TextStyle _getTitleStyle(bool isMobile) {
    return isMobile
        ? AppTextStyles.heading1.copyWith(color: AppColors.white)
        : AppTextStyles.headingLarge.copyWith(color: AppColors.white);
  }

  Widget _buildMobileFilters() {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(width: 150, child: _buildStatusFilter()),
            SizedBox(width: 140, child: _buildBillFilter()),
          ],
        ),
        const SizedBox(height: 8),
        _buildDateFilter(),
        const SizedBox(height: 12),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _refreshAppointments,
        ),
      ],
    );
  }

  Widget _buildStatsGrid(AppointmentStats stats, bool isMobile) {
    final crossAxisCount = _getCrossAxisCount(context);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      childAspectRatio: _getChildAspectRatio(context),
      crossAxisSpacing: isMobile ? 12 : 16,
      mainAxisSpacing: isMobile ? 12 : 16,
      children: [
        _StatCard(
          title: 'total'.tr(),
          value: stats.total.toString(),
          icon: Icons.calendar_today,
          color: AppColors.primary,
          gradient: AppColors.primaryGradient,
          isMobile: isMobile,
        ),
        _StatCard(
          title: "today's".tr(),
          value: stats.today.toString(),
          icon: Icons.today,
          color: AppColors.success,
          gradient: const LinearGradient(colors: [
            Color.fromARGB(255, 52, 158, 73),
            Color.fromARGB(255, 70, 111, 81)
          ]),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'pending'.tr(),
          value: stats.pending.toString(),
          icon: Icons.pending,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'scheduled'.tr(),
          value: stats.scheduled.toString(),
          icon: Icons.schedule,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'cancelled'.tr(),
          value: stats.cancelled.toString(),
          icon: Icons.cancel,
          color: AppColors.error,
          gradient: const LinearGradient(
            colors: [
              Color.fromARGB(255, 245, 55, 55),
              Color.fromARGB(255, 187, 102, 102)
            ],
          ),
          isMobile: isMobile,
        ),
        // _StatCard(
        //   title: 'refunded'.tr(),
        //   value: stats.completed.toString(),
        //   icon: Icons.money_off,
        //   color: AppColors.warning,
        //   gradient: const LinearGradient(
        //     colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
        //   ),
        //   isMobile: isMobile,
        // ),
      ],
    );
  }

  Widget _buildStatsShimmer(bool isMobile) {
    final crossAxisCount = _getCrossAxisCount(context);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      childAspectRatio: _getChildAspectRatio(context),
      crossAxisSpacing: isMobile ? 12 : 16,
      mainAxisSpacing: isMobile ? 12 : 16,
      children: [
        _LoadStatCard(
          title: 'total'.tr(),
          icon: Icons.calendar_today,
          color: AppColors.primary,
          gradient: AppColors.primaryGradient,
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'pending'.tr(),
          icon: Icons.pending,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'scheduled'.tr(),
          icon: Icons.schedule,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'cancelled'.tr(),
          icon: Icons.cancel,
          color: AppColors.error,
          gradient: const LinearGradient(
            colors: [
              Color.fromARGB(255, 245, 55, 55),
              Color.fromARGB(255, 187, 102, 102)
            ],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'refunded'.tr(),
          icon: Icons.money_off,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
      ],
    );
  }

  Widget _buildStatsError(dynamic error, bool isMobile) {
    return Container(
      height: isMobile ? 90 : 110,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: AppBorderRadius.borderRadiusLG,
        border: Border.all(color: AppColors.error),
      ),
      child: Center(
        child: Text(
          'error_loading_stats'.tr(),
          style: AppTextStyles.body.copyWith(color: AppColors.error),
        ),
      ),
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 2;
    if (screenWidth < 768) return 3;
    return 6;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 1.1;
    return 1.5;
  }
}

class AppointmentDataSource extends DataGridSource {
  AppointmentDataSource({
    required List<Appointment> appointments,
    required this.onViewDetails,
    required this.canGenerateBill,
    required this.onGenerateBill,
  }) {
    _appointments = appointments
        .map<DataGridRow>((appointment) => DataGridRow(cells: [
              DataGridCell<String>(
                  columnName: 'patient', value: appointment.patientName),
              DataGridCell<String>(
                  columnName: 'staff',
                  value:
                      '${appointment.medicalStaffName}\n${appointment.specialization}'),
              DataGridCell<String>(
                  columnName: 'date',
                  value:
                      '${appointment.appointmentDate.day}/${appointment.appointmentDate.month}/${appointment.appointmentDate.year}'),
              DataGridCell<String>(
                  columnName: 'type', value: appointment.typeDisplay),
              DataGridCell<Widget>(
                  columnName: 'status', value: _buildStatusChip(appointment)),
              DataGridCell<String>(
                  columnName: 'fee', value: '${appointment.serviceFee} SDG'),
              DataGridCell<Widget>(
                  columnName: 'billing', value: _buildBillingChip(appointment)),
            ]))
        .toList();
  }

  late List<DataGridRow> _appointments;
  final Function(Appointment) onViewDetails;
  final bool canGenerateBill;
  final Function(Appointment) onGenerateBill;

  @override
  List<DataGridRow> get rows => _appointments;

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((dataGridCell) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: dataGridCell.value is Widget
            ? dataGridCell.value
            : Text(dataGridCell.value.toString()),
      );
    }).toList());
  }

  Widget _buildStatusChip(Appointment appointment) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: appointment.statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appointment.statusColor),
      ),
      child: Text(
        appointment.statusDisplay,
        style: TextStyle(
          color: appointment.statusColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildBillingChip(Appointment appointment) {
    final billingStatus = appointment.billingStatus;

    if (appointment.serviceFee <= 0) {
      return _buildChip(
        text: 'no_fee'.tr(),
        color: AppColors.grey400,
      );
    }

    // Handle cancelled appointments with billing status
    if (appointment.isCancelled) {
      switch (billingStatus) {
        case 'refunded':
          return _buildRefundedChip(appointment);
        case 'paid':
        case 'billed':
          return _buildCancelledWithPaymentChip(appointment);
        case 'cancelled':
        case 'pending':
        case 'overdue':
        default:
          return _buildCancelledChip();
      }
    }

    // Handle active appointments with billing status
    switch (billingStatus) {
      case 'paid':
        return _buildChip(text: 'paid'.tr(), color: AppColors.success);
      case 'billed':
        return _buildChip(
            text: 'partial_payment'.tr(), color: AppColors.warning);
      case 'overdue':
        return _buildChip(text: 'overdue'.tr(), color: AppColors.error);
      case 'refunded':
        return _buildRefundedChip(appointment);
      case 'cancelled':
        return _buildCancelledChip();
      default:
        return _buildPendingBillChip(appointment);
    }
  }

// Helper methods for different chip types
  Widget _buildChip({
    required String text,
    required Color color,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: onTap != null || trailing != null
          ? GestureDetector(
              onTap: onTap,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 4),
                    trailing,
                  ],
                ],
              ),
            )
          : Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
    );
  }

  Widget _buildRefundedChip(Appointment appointment) {
    return _buildChip(
      text: 'refunded'.tr(),
      color: AppColors.success,
    );
  }

  Widget _buildCancelledWithPaymentChip(Appointment appointment) {
    return _buildChip(
      text: 'has_refund'.tr(),
      color: AppColors.error,
      onTap: () => onViewDetails(appointment),
      trailing: const Icon(
        Icons.replay,
        size: 14,
        color: AppColors.error,
      ),
    );
  }

  Widget _buildCancelledChip() {
    return _buildChip(
      text: 'is_cancelled'.tr(),
      color: AppColors.error,
    );
  }

  Widget _buildPendingBillChip(Appointment appointment) {
    return _buildChip(
      text: 'needs_bill'.tr(),
      color: AppColors.warning,
      trailing: canGenerateBill
          ? GestureDetector(
              onTap: () => onGenerateBill(appointment),
              child: Icon(
                Icons.add_circle_outline,
                size: 14,
                color: AppColors.warning,
              ),
            )
          : null,
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;
  final bool isMobile;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isMobile ? 90 : 110,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: AppBorderRadius.borderRadiusLG,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppBorderRadius.borderRadiusMD,
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const Spacer(),
                Text(
                  value,
                  style: (isMobile
                          ? AppTextStyles.heading3
                          : AppTextStyles.heading2)
                      .copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadStatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Gradient gradient;
  final bool isMobile;

  const _LoadStatCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isMobile ? 90 : 110,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: AppBorderRadius.borderRadiusLG,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppBorderRadius.borderRadiusMD,
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const Spacer(),
                LoadingAnimationWidget.threeRotatingDots(
                  color: AppColors.white,
                  size: 35,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
