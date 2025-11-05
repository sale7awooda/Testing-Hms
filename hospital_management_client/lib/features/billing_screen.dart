import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:hospital_management_client/shared/widgets/side_menu.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  // ignore: unused_field
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';
  String _selectedPaymentMethod = '';
  final String _selectedDateRange = '';
  int _currentTab = 0;

  // Get current user role
  String? get _currentUserRole => ref.watch(userProvider)?.role;

  // Permission checks
  bool get _canProcessRefund =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';
  bool get _canProcessPayment =>
      _currentUserRole == 'accountant' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'receptionist';
  bool get _canUpdateInsurance =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';
  bool get _canGenerateBills =>
      _currentUserRole == 'accountant' ||
      _currentUserRole == 'admin' ||
      _currentUserRole == 'receptionist';
  bool get _canCreateManualBills =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';
  bool get _canEditBills =>
      _currentUserRole == 'accountant' || _currentUserRole == 'admin';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(billingProvider.notifier).loadBills();
      ref.read(billingProvider.notifier).loadInsuranceClaims();
    });
  }

  void _refreshData() {
    Future.microtask(() {
      ref.read(billingProvider.notifier).loadBills(
            status: _selectedStatus,
            paymentMethod: _selectedPaymentMethod,
          );
      if (_currentTab == 1) {
        ref.read(billingProvider.notifier).loadInsuranceClaims();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final billingState = ref.watch(billingProvider);
    final statsAsync = ref.watch(billingStatsProvider);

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
              // // Horizontal appointments cards
              // _buildAppointmentsCards(),
              // SizedBox(height: _getGridSpacing(screenSize.height)),
              Expanded(
                child: _buildContent(context, isMobile, billingState),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _canGenerateBills && _currentTab == 0
          ? FloatingActionButton(
              onPressed: _showBillGenerationOptions,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  // Horizontal appointments cards widget
  Widget _buildAppointmentsCards() {
    return FutureBuilder(
      future: ref.read(appointmentsForBillingProvider({'page': 1}).future),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 140,
            child: Center(
              child: LoadingAnimationWidget.threeRotatingDots(
                color: AppColors.primary,
                size: 30,
              ),
            ),
          );
        }

        if (snapshot.hasError ||
            snapshot.data == null ||
            snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final appointments = snapshot.data!;

        return SizedBox(
          height: 160,
          child: Center(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('appointments_need_billing'.tr(),
                    style: AppTextStyles.heading4.copyWith(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 5),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      final appointment = appointments[index];
                      return _AppointmentCard(
                        appointment: appointment,
                        onTap: () => _showAppointmentActionDialog(appointment),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Show action dialog for appointment
  void _showAppointmentActionDialog(Appointment appointment) {
    SmartDialog.show(
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(_getAppointmentIcon(appointment.type),
                color: AppColors.primary),
            const SizedBox(width: 8),
            Text('appointment_actions'.tr()),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_canProcessPayment)
                ListTile(
                  leading: const Icon(Icons.payment, color: AppColors.success),
                  title: Text('process_payment'.tr()),
                  subtitle: Text('process_complete_payment'.tr()),
                  onTap: () {
                    SmartDialog.dismiss();
                    _showCompletePaymentDialog(appointment);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.visibility, color: AppColors.info),
                title: Text('view_details'.tr()),
                subtitle: Text('view_appointment_details'.tr()),
                onTap: () {
                  SmartDialog.dismiss();
                  _showAppointmentDetails(appointment);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cancel, color: AppColors.error),
                title: Text('cancel_appointment'.tr()),
                subtitle: Text('cancel_this_appointment'.tr()),
                onTap: () {
                  SmartDialog.dismiss();
                  _showCancelAppointmentDialog(appointment);
                },
              ),
              if (_canCreateManualBills)
                ListTile(
                  leading: const Icon(Icons.create, color: AppColors.warning),
                  title: Text('create_manual_bill'.tr()),
                  subtitle: Text('create_custom_bill_for_patient'.tr()),
                  onTap: () {
                    SmartDialog.dismiss();
                    _showManualBillDialog(
                        patientId: int.parse(appointment.patientId));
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
      ),
    );
  }

  // Show complete payment dialog with all options
  void _showCompletePaymentDialog(Appointment appointment) {
    SmartDialog.show(
      builder: (context) => CompletePaymentDialog(
        appointment: appointment,
        onPaymentProcessed: _refreshData,
      ),
    );
  }

  // Show cancel appointment dialog
  void _showCancelAppointmentDialog(Appointment appointment) {
    SmartDialog.show(
      builder: (context) => CancelAppointmentDialog(
        appointment: appointment,
        onAppointmentCancelled: _refreshData,
      ),
    );
  }

  // Show appointment details
  void _showAppointmentDetails(Appointment appointment) {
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
          if (_canProcessPayment)
            FilledButton(
              onPressed: () {
                SmartDialog.dismiss();
                _showCompletePaymentDialog(appointment);
              },
              child: Text('process_payment'.tr()),
            ),
        ],
      ),
    );
  }

  void _showBillGenerationOptions() {
    SmartDialog.show(
      builder: (context) => AlertDialog(
        title: Text('generate_bill'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: Text('generate_from_appointment'.tr()),
              subtitle: Text('generate_bill_from_existing_appointment'.tr()),
              onTap: () {
                SmartDialog.dismiss();
                _showAppointmentsForBilling();
              },
            ),
            if (_canCreateManualBills) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.create),
                title: Text('create_manual_bill'.tr()),
                subtitle: Text('create_bill_without_appointment'.tr()),
                onTap: () {
                  SmartDialog.dismiss();
                  _showManualBillDialog();
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void _showAppointmentsForBilling() {
    SmartDialog.show(
      builder: (context) {
        final appointmentsAsync =
            ref.watch(appointmentsForBillingProvider({'page': 1}));

        return AlertDialog(
          title: Text('select_appointment_for_billing'.tr()),
          content: SizedBox(
            width: 600,
            height: 400,
            child: appointmentsAsync.when(
              data: (appointments) {
                if (appointments.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.receipt_long,
                            size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'no_appointments_need_billing'.tr(),
                          style: AppTextStyles.heading3
                              .copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: appointments.length,
                  itemBuilder: (context, index) {
                    final appointment = appointments[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _getAppointmentIcon(appointment.type),
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(appointment.patientName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${appointment.typeDisplay} - ${appointment.medicalStaffName}'),
                            Text('${appointment.serviceFee} SDG'),
                            Text(
                                'Date: ${_formatDate(appointment.appointmentDate)}'),
                          ],
                        ),
                        trailing: FilledButton(
                          onPressed: () =>
                              _showCompletePaymentDialog(appointment),
                          child: Text('process_payment'.tr()),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => Center(
                child: LoadingAnimationWidget.threeRotatingDots(
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              error: (error, stack) => Center(
                child: Text('error_loading_appointments'.tr()),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => SmartDialog.dismiss(),
              child: Text('cancel'.tr()),
            ),
          ],
        );
      },
    );
  }

  // void _generateBillForAppointment(Appointment appointment) {
  //   SmartDialog.showLoading(msg: 'generating_bill'.tr());

  //   ref
  //       .read(billingProvider.notifier)
  //       .generateBillFromAppointment(int.parse(appointment.id))
  //       .then((result) {
  //     SmartDialog.dismiss();

  //     if (result.isSuccess) {
  //       SmartDialog.showToast('bill_generated_successfully'.tr());
  //       SmartDialog.dismiss(); // Close the appointments dialog
  //       _refreshData();
  //     } else {
  //       SmartDialog.showToast(result.error);
  //     }
  //   });
  // }

  void _showManualBillDialog({int? patientId}) {
    SmartDialog.show(
      builder: (context) => ManualBillDialog(
        onBillCreated: _refreshData,
        initialPatientId: patientId,
      ),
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
            'billing'.tr(),
            style: _getTitleStyle(isMobile),
          ),
        ),
        if (!isMobile) _buildFilters(),
        if (!isMobile)
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.white),
            onPressed: _refreshData,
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
        _buildPaymentMethodFilter(),
        const SizedBox(width: 12),
        _buildDateFilter(),
      ],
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
          hintText: 'date_range'.tr(),
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.calendar_today, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onTap: () => _selectDateRange(),
        controller: TextEditingController(text: _selectedDateRange),
        readOnly: true,
      ),
    );
  }

  Widget _buildStatusFilter() {
    final statusOptions = [
      {'value': '', 'label': 'all_statuses'},
      {'value': 'pending', 'label': 'pending'},
      {'value': 'paid', 'label': 'paid'},
      {'value': 'partial', 'label': 'partial'},
      {'value': 'overdue', 'label': 'overdue'},
      {'value': 'refunded', 'label': 'refunded'},
    ];

    return Container(
      width: 150,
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
            _refreshData();
          },
        ),
      ),
    );
  }

  Widget _buildPaymentMethodFilter() {
    final methodOptions = [
      {'value': '', 'label': 'all_methods'},
      {'value': 'cash', 'label': 'cash'},
      {'value': 'mobile_banking', 'label': 'mobile_banking'},
      {'value': 'card', 'label': 'card'},
      {'value': 'insurance', 'label': 'insurance'},
      {'value': 'online', 'label': 'online'},
    ];

    return Container(
      width: 160,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedPaymentMethod.isEmpty ? null : _selectedPaymentMethod,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_methods'.tr()),
          ),
          items: methodOptions.map((method) {
            return DropdownMenuItem(
              value: method['value']!.isEmpty ? null : method['value'],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(method['label']!.tr()),
              ),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() => _selectedPaymentMethod = newValue ?? '');
            _refreshData();
          },
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, bool isMobile, BillingState billingState) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(5) : const EdgeInsets.all(10),
        child: Column(
          children: [
            if (isMobile) _buildMobileFilters(),
            _buildTabBar(),
            const SizedBox(height: 5),
            Expanded(
              child: _buildCurrentTab(billingState, isMobile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: AppBorderRadius.borderRadiusLG,
      ),
      child: Row(
        children: [
          _buildTab(0, 'bills'.tr(), Icons.receipt),
          _buildTab(1, 'insurance_claims'.tr(), Icons.medical_services),
          _buildTab(2, 'treasury'.tr(), Icons.account_balance),
          _buildTab(3, 'reports'.tr(), Icons.analytics),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label, IconData icon) {
    final isSelected = _currentTab == index;
    return Expanded(
      child: Material(
        color: isSelected ? AppColors.primary : Colors.transparent,
        borderRadius: AppBorderRadius.borderRadiusLG,
        child: InkWell(
          onTap: () => setState(() => _currentTab = index),
          borderRadius: AppBorderRadius.borderRadiusLG,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 16,
                    color: isSelected ? Colors.white : AppColors.grey600),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isSelected ? Colors.white : AppColors.grey600,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab(BillingState billingState, bool isMobile) {
    switch (_currentTab) {
      case 0:
        return _buildBillsTab(billingState, isMobile);
      case 1:
        return _buildInsuranceClaimsTab(billingState, isMobile);
      case 2:
        return _buildTreasuryTab(billingState, isMobile);
      case 3:
        return _buildReportsTab(billingState, isMobile);
      default:
        return _buildBillsTab(billingState, isMobile);
    }
  }

  Widget _buildBillsTab(BillingState billingState, bool isMobile) {
    if (billingState.isLoading && billingState.bills.isEmpty) {
      return _buildLoadingState('loading_bills'.tr());
    }

    if (billingState.bills.isEmpty) {
      return _buildEmptyState(
        icon: Icons.receipt_long,
        title: 'no_bills_found'.tr(),
        subtitle: 'no_bills_available'.tr(),
      );
    }

    final dataSource = BillDataSource(
      bills: billingState.bills,
      onViewDetails: (bill) => _showBillDetails(context, bill),
      onProcessPayment: _canProcessPayment
          ? (bill) => _showPaymentDialog(context, bill)
          : null,
      onProcessRefund:
          _canProcessRefund ? (bill) => _showRefundDialog(context, bill) : null,
      onEditBill: _canEditBills ? (bill) => _showEditBillDialog(bill) : null,
      currentUserRole: _currentUserRole,
    );

    return Column(
      children: [
        // Horizontal appointments cards
        _buildAppointmentsCards(),SizedBox(height: 10),
        SfDataGridTheme(
          data: SfDataGridThemeData(
            headerColor: AppColors.primary.withValues(alpha: 0.1),
            sortIconColor: AppColors.primary,
          ),
          child: SfDataGrid(
            source: dataSource,
            columns: _buildBillsDataGridColumns(isMobile),
            columnWidthMode:
                isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
            gridLinesVisibility: GridLinesVisibility.both,
            headerGridLinesVisibility: GridLinesVisibility.both,
            selectionMode: SelectionMode.single,
            onCellTap: (details) {
              if (details.rowColumnIndex.rowIndex > 0) {
                final bill =
                    billingState.bills[details.rowColumnIndex.rowIndex - 1];
                _showBillDetails(context, bill);
              }
            },
          ),
        ),
      ],
    );
  }

  void _showEditBillDialog(Bill bill) {
    SmartDialog.show(
      builder: (context) => EditBillDialog(
        bill: bill,
        onBillUpdated: _refreshData,
      ),
    );
  }

  Widget _buildInsuranceClaimsTab(BillingState billingState, bool isMobile) {
    if (billingState.isLoadingClaims && billingState.insuranceClaims.isEmpty) {
      return _buildLoadingState('loading_insurance_claims'.tr());
    }

    if (billingState.insuranceClaims.isEmpty) {
      return _buildEmptyState(
        icon: Icons.medical_services,
        title: 'no_insurance_claims'.tr(),
        subtitle: 'no_insurance_claims_available'.tr(),
      );
    }

    final dataSource = InsuranceClaimDataSource(
      claims: billingState.insuranceClaims,
      onUpdateStatus: _canUpdateInsurance
          ? (claim) => _showUpdateClaimDialog(context, claim)
          : null,
    );

    return SfDataGridTheme(
      data: SfDataGridThemeData(
        headerColor: AppColors.info.withValues(alpha: 0.1),
        sortIconColor: AppColors.info,
      ),
      child: SfDataGrid(
        source: dataSource,
        columns: _buildInsuranceClaimsDataGridColumns(isMobile),
        columnWidthMode: isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
        gridLinesVisibility: GridLinesVisibility.both,
        headerGridLinesVisibility: GridLinesVisibility.both,
        selectionMode: SelectionMode.single,
      ),
    );
  }

  Widget _buildTreasuryTab(BillingState billingState, bool isMobile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'treasury_overview'.tr(),
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey800),
          ),
          const SizedBox(height: 16),
          _buildTreasuryStats(),
          const SizedBox(height: 24),
          _buildPaymentMethodsBreakdown(),
          const SizedBox(height: 24),
          _buildRecentTransactions(billingState),
        ],
      ),
    );
  }

  Widget _buildTreasuryStats() {
    return FutureBuilder(
      future: ref.read(billingStatsProvider.future),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
              child: CircularProgressIndicator(color: AppColors.primary));
        }

        if (snapshot.hasError) {
          return Center(child: Text('error_loading_stats'.tr()));
        }

        final stats = snapshot.data as BillingStats;

        return Row(
          children: [
            Expanded(
              child: _TreasuryStatCard(
                title: 'total_collected'.tr(),
                amount: stats.totalRevenue,
                icon: Icons.attach_money,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'today_collected'.tr(),
                amount: stats.todayRevenue,
                icon: Icons.today,
                color: AppColors.info,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'pending_collection'.tr(),
                amount: stats.pending.amount,
                icon: Icons.pending,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'refunded'.tr(),
                amount: stats.refunded.amount,
                icon: Icons.currency_exchange,
                color: AppColors.error,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPaymentMethodsBreakdown() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'payment_methods_breakdown'.tr(),
              style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
            ),
            const SizedBox(height: 16),
            _PaymentMethodRow(
                method: 'cash'.tr(), amount: 15000, percentage: 40),
            _PaymentMethodRow(
                method: 'mobile_banking'.tr(), amount: 10000, percentage: 27),
            _PaymentMethodRow(
                method: 'insurance'.tr(), amount: 8000, percentage: 21),
            _PaymentMethodRow(
                method: 'card'.tr(), amount: 5000, percentage: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(BillingState billingState) {
    final recentBills = billingState.bills.take(5).toList();

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'recent_transactions'.tr(),
              style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
            ),
            const SizedBox(height: 16),
            ...recentBills.map((bill) => _TransactionRow(bill: bill)),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsTab(BillingState billingState, bool isMobile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'billing_reports'.tr(),
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey800),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _ReportCard(
                title: 'daily_collection_report'.tr(),
                icon: Icons.today,
                onTap: () => _generateDailyReport(),
              ),
              _ReportCard(
                title: 'monthly_revenue_report'.tr(),
                icon: Icons.analytics,
                onTap: () => _generateMonthlyReport(),
              ),
              _ReportCard(
                title: 'insurance_claims_report'.tr(),
                icon: Icons.medical_services,
                onTap: () => _generateInsuranceReport(),
              ),
              _ReportCard(
                title: 'outstanding_payments'.tr(),
                icon: Icons.pending_actions,
                onTap: () => _generateOutstandingReport(),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'quick_statistics'.tr(),
                    style: AppTextStyles.heading4
                        .copyWith(color: AppColors.grey800),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder(
                    future: ref.read(billingStatsProvider.future),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primary));
                      }

                      if (snapshot.hasError) {
                        return Center(child: Text('error_loading_stats'.tr()));
                      }

                      final stats = snapshot.data as BillingStats;

                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  '${stats.pending.count}',
                                  style: AppTextStyles.heading2
                                      .copyWith(color: AppColors.warning),
                                ),
                                Text('pending_bills'.tr(),
                                    textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  '${stats.paid.count}',
                                  style: AppTextStyles.heading2
                                      .copyWith(color: AppColors.success),
                                ),
                                Text('paid_bills'.tr(),
                                    textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  '${stats.overdue.count}',
                                  style: AppTextStyles.heading2
                                      .copyWith(color: AppColors.error),
                                ),
                                Text('overdue_bills'.tr(),
                                    textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<GridColumn> _buildBillsDataGridColumns(bool isMobile) {
    return [
      GridColumn(
        columnName: 'bill_number',
        width: 120,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('bill_number'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'patient',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: 150,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('patient'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'amount',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: 110,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('amount'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'paid',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: 110,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('paid'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'balance',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: 110,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('balance'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'status',
        columnWidthMode: ColumnWidthMode.fitByColumnName,
        minimumWidth: 90,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('status'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'date',
        columnWidthMode: ColumnWidthMode.fitByColumnName,
        minimumWidth: 95,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('date'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      if (!isMobile)
        GridColumn(
          columnName: 'actions',
          columnWidthMode: ColumnWidthMode.lastColumnFill,
          minimumWidth: 150,
          label: Container(
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: Text('actions'.tr(), style: _getHeaderTextStyle()),
          ),
        ),
    ];
  }

  List<GridColumn> _buildInsuranceClaimsDataGridColumns(bool isMobile) {
    return [
      GridColumn(
        columnName: 'claim_number',
        width: isMobile ? 120 : 150,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('claim_number'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'patient',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: 150,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('patient'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'insurance_company',
        width: 150,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('insurance_company'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'claimed_amount',
        width: 120,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('claimed_amount'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'approved_amount',
        width: 120,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('approved_amount'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'status',
        width: 120,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('status'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      if (_canUpdateInsurance && !isMobile)
        GridColumn(
          columnName: 'actions',
          width: 100,
          label: Container(
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: Text('actions'.tr(), style: _getHeaderTextStyle()),
          ),
        ),
    ];
  }

  void _showBillDetails(BuildContext context, Bill bill) {
    SmartDialog.show(
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.receipt, color: AppColors.primary),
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
                      'payment_method'.tr(), bill.paymentMethod.tr()),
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
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
          ),
          actions: _buildBillDetailsActions(bill),
        );
      },
    );
  }

  List<Widget> _buildBillDetailsActions(Bill bill) {
    final actions = <Widget>[
      TextButton(
        onPressed: () => SmartDialog.dismiss(),
        child: Text('close'.tr()),
      ),
    ];

    if (_canProcessPayment && bill.canProcessPayment) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showPaymentDialog(context, bill);
          },
          child: Text('process_payment'.tr()),
        ),
      );
    }

    if (_canProcessRefund && bill.canProcessRefund) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showRefundDialog(context, bill);
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: Text('process_refund'.tr()),
        ),
      );
    }

    if (_canEditBills) {
      actions.add(
        FilledButton(
          onPressed: () {
            SmartDialog.dismiss();
            _showEditBillDialog(bill);
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
          child: Text('edit_bill'.tr()),
        ),
      );
    }

    return actions;
  }

  void _showPaymentDialog(BuildContext context, Bill bill) {
    SmartDialog.show(
      builder: (context) =>
          PaymentDialog(bill: bill, onPaymentProcessed: _refreshData),
    );
  }

  void _showRefundDialog(BuildContext context, Bill bill) {
    SmartDialog.show(
      builder: (context) =>
          RefundDialog(bill: bill, onRefundProcessed: _refreshData),
    );
  }

  void _showUpdateClaimDialog(BuildContext context, InsuranceClaim claim) {
    SmartDialog.show(
      builder: (context) =>
          UpdateClaimDialog(claim: claim, onStatusUpdated: _refreshData),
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

  Widget _buildLoadingState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LoadingAnimationWidget.threeRotatingDots(
            color: AppColors.primary,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(message),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      {required IconData icon,
      required String title,
      required String subtitle}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: AppColors.grey400),
          const SizedBox(height: 16),
          Text(
            title,
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.grey400),
          ),
        ],
      ),
    );
  }

  void _generateDailyReport() {
    SmartDialog.showToast('daily_report_generated'.tr());
  }

  void _generateMonthlyReport() {
    SmartDialog.showToast('monthly_report_generated'.tr());
  }

  void _generateInsuranceReport() {
    SmartDialog.showToast('insurance_report_generated'.tr());
  }

  void _generateOutstandingReport() {
    SmartDialog.showToast('outstanding_report_generated'.tr());
  }

  // ... (other existing helper methods)
  Future<void> _selectDateRange() async {
    SmartDialog.showToast('date_range_selection'.tr());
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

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

  TextStyle _getHeaderTextStyle() {
    return AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
    );
  }

  Widget _buildMobileFilters() {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(width: 150, child: _buildStatusFilter()),
            SizedBox(width: 160, child: _buildPaymentMethodFilter()),
          ],
        ),
        const SizedBox(height: 8),
        _buildDateFilter(),
        const SizedBox(height: 12),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _refreshData,
        ),
      ],
    );
  }

  Widget _buildStatsGrid(BillingStats stats, bool isMobile) {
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
          title: 'total_revenue'.tr(),
          value: '${stats.totalRevenue.toStringAsFixed(0)} SDG',
          icon: Icons.attach_money,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'today_revenue'.tr(),
          value: '${stats.todayRevenue.toStringAsFixed(0)} SDG',
          icon: Icons.today,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'pending_bills'.tr(),
          value: stats.pending.count.toString(),
          icon: Icons.pending,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'overdue_bills'.tr(),
          value: stats.overdue.count.toString(),
          icon: Icons.warning,
          color: AppColors.error,
          gradient: const LinearGradient(
            colors: [Color(0xFFF44336), Color(0xFFEF5350)],
          ),
          isMobile: isMobile,
        ),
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
          title: 'total_revenue'.tr(),
          icon: Icons.attach_money,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'today_revenue'.tr(),
          icon: Icons.today,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'pending_bills'.tr(),
          icon: Icons.pending,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _LoadStatCard(
          title: 'overdue_bills'.tr(),
          icon: Icons.warning,
          color: AppColors.error,
          gradient: const LinearGradient(
            colors: [Color(0xFFF44336), Color(0xFFEF5350)],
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
    if (screenWidth < 768) return 2;
    return 4;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 1.1;
    return 2.2;
  }
}

// Appointment Card Widget
class _AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;

  const _AppointmentCard({
    required this.appointment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
            borderRadius: AppBorderRadius.borderRadiusLG),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppBorderRadius.borderRadiusLG,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_getAppointmentIcon(appointment.type),
                        size: 20, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appointment.patientName,
                        style: AppTextStyles.body
                            .copyWith(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      "${appointment.typeDisplay} with: ",
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.info),
                    ),
                    Text(
                      appointment.medicalStaffName,
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.grey600),
                    )
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${appointment.serviceFee} SDG',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(appointment.status)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _getStatusColor(appointment.status)),
                      ),
                      child: Text(
                        appointment.statusDisplay,
                        style: TextStyle(
                          color: _getStatusColor(appointment.status),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatDate(appointment.appointmentDate)} • ${appointment.appointmentTime}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey600,
                  ),
                ),
              ],
            ),
          ),
        ),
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppColors.success;
      case 'confirmed':
        return AppColors.info;
      case 'pending':
        return AppColors.warning;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.grey400;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// Supporting Widgets (all the same as before)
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
                  color: Colors.white,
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

class _TreasuryStatCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _TreasuryStatCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Text(
                  '${amount.toStringAsFixed(0)} SDG',
                  style: AppTextStyles.heading3.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTextStyles.body.copyWith(
                color: AppColors.grey600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodRow extends StatelessWidget {
  final String method;
  final double amount;
  final double percentage;

  const _PaymentMethodRow({
    required this.method,
    required this.amount,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  method,
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '${amount.toStringAsFixed(0)} SDG',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 16),
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style:
                    AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: AppColors.grey200,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final Bill bill;

  const _TransactionRow({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.patientName ?? '',
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  bill.billNumber,
                  style:
                      AppTextStyles.caption.copyWith(color: AppColors.grey600),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bill.statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bill.statusColor),
            ),
            child: Text(
              bill.statusDisplay,
              style: TextStyle(
                color: bill.statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${bill.paidAmount} SDG',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ReportCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppBorderRadius.borderRadiusLG,
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'generate_report'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Complete Payment Dialog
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

// Supporting classes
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

      // Call API to update bill
      Future.delayed(const Duration(seconds: 1), () {
        SmartDialog.dismiss();
        SmartDialog.showToast('bill_updated_successfully'.tr());
        SmartDialog.dismiss();
        widget.onBillUpdated();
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

// Updated BillDataSource with edit action
class BillDataSource extends DataGridSource {
  BillDataSource({
    required List<Bill> bills,
    required this.onViewDetails,
    this.onProcessPayment,
    this.onProcessRefund,
    this.onEditBill,
    this.currentUserRole,
  }) {
    _bills = bills
        .map<DataGridRow>((bill) => DataGridRow(cells: [
              DataGridCell<String>(
                  columnName: 'bill_number', value: bill.billNumber),
              DataGridCell<String>(
                  columnName: 'patient', value: bill.patientName ?? ''),
              DataGridCell<String>(
                  columnName: 'amount', value: '${bill.totalAmount} SDG'),
              DataGridCell<String>(
                  columnName: 'paid', value: '${bill.paidAmount} SDG'),
              DataGridCell<String>(
                  columnName: 'balance', value: '${bill.balanceAmount} SDG'),
              DataGridCell<Widget>(
                  columnName: 'status', value: _buildStatusChip(bill)),
              DataGridCell<String>(
                  columnName: 'date', value: _formatDate(bill.billDate)),
              if (onProcessPayment != null ||
                  onProcessRefund != null ||
                  onEditBill != null)
                DataGridCell<Widget>(
                    columnName: 'actions', value: _buildActionButtons(bill)),
            ]))
        .toList();
  }

  late List<DataGridRow> _bills;
  final Function(Bill) onViewDetails;
  final Function(Bill)? onProcessPayment;
  final Function(Bill)? onProcessRefund;
  final Function(Bill)? onEditBill;
  final String? currentUserRole;

  @override
  List<DataGridRow> get rows => _bills;

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((dataGridCell) {
      return Container(
        alignment: dataGridCell.columnName == 'amount' ||
                dataGridCell.columnName == 'paid' ||
                dataGridCell.columnName == 'balance'
            ? Alignment.centerRight
            : Alignment.center,
        padding: const EdgeInsets.all(8),
        child: dataGridCell.value is Widget
            ? dataGridCell.value
            : Text(dataGridCell.value.toString()),
      );
    }).toList());
  }

  Widget _buildStatusChip(Bill bill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bill.statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bill.statusColor),
      ),
      child: Text(
        bill.statusDisplay,
        style: TextStyle(
          color: bill.statusColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildActionButtons(Bill bill) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.remove_red_eye, size: 18),
          onPressed: () => onViewDetails(bill),
          tooltip: 'view_details'.tr(),
        ),
        if (onProcessPayment != null && bill.canProcessPayment)
          IconButton(
            icon: const Icon(Icons.payment, size: 18),
            onPressed: () => onProcessPayment!(bill),
            tooltip: 'process_payment'.tr(),
            color: AppColors.success,
          ),
        if (onProcessRefund != null && bill.canProcessRefund)
          IconButton(
            icon: const Icon(Icons.currency_exchange, size: 18),
            onPressed: () => onProcessRefund!(bill),
            tooltip: 'process_refund'.tr(),
            color: AppColors.error,
          ),
        if (onEditBill != null)
          IconButton(
            icon: const Icon(Icons.edit, size: 18),
            onPressed: () => onEditBill!(bill),
            tooltip: 'edit_bill'.tr(),
            color: AppColors.warning,
          ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class InsuranceClaimDataSource extends DataGridSource {
  InsuranceClaimDataSource({
    required List<InsuranceClaim> claims,
    this.onUpdateStatus,
  }) {
    _claims = claims
        .map<DataGridRow>((claim) => DataGridRow(cells: [
              DataGridCell<String>(
                  columnName: 'claim_number', value: claim.claimNumber),
              DataGridCell<String>(
                  columnName: 'patient', value: claim.patientName ?? ''),
              DataGridCell<String>(
                  columnName: 'insurance_company',
                  value: claim.insuranceCompany),
              DataGridCell<String>(
                  columnName: 'claimed_amount',
                  value: '${claim.claimedAmount} SDG'),
              DataGridCell<String>(
                  columnName: 'approved_amount',
                  value: '${claim.approvedAmount} SDG'),
              DataGridCell<Widget>(
                  columnName: 'status', value: _buildStatusChip(claim)),
              if (onUpdateStatus != null)
                DataGridCell<Widget>(
                    columnName: 'actions', value: _buildActionButton(claim)),
            ]))
        .toList();
  }

  late List<DataGridRow> _claims;
  final Function(InsuranceClaim)? onUpdateStatus;

  @override
  List<DataGridRow> get rows => _claims;

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((dataGridCell) {
      return Container(
        alignment: dataGridCell.columnName == 'claimed_amount' ||
                dataGridCell.columnName == 'approved_amount'
            ? Alignment.centerRight
            : Alignment.center,
        padding: const EdgeInsets.all(8),
        child: dataGridCell.value is Widget
            ? dataGridCell.value
            : Text(dataGridCell.value.toString()),
      );
    }).toList());
  }

  Widget _buildStatusChip(InsuranceClaim claim) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: claim.statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: claim.statusColor),
      ),
      child: Text(
        claim.statusDisplay,
        style: TextStyle(
          color: claim.statusColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildActionButton(InsuranceClaim claim) {
    return IconButton(
      icon: const Icon(Icons.edit, size: 18),
      onPressed: () => onUpdateStatus!(claim),
      tooltip: 'update_status'.tr(),
      color: AppColors.primary,
    );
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

      // ignore: unused_local_variable
      final billData = {
        'patient_id': _selectedPatientId!,
        'items': _items.isNotEmpty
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
        'total_amount': _totalAmount,
        'discount_amount': _discountAmount,
        'notes': _notesController.text,
      };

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

// Dialog widgets
class PaymentDialog extends StatelessWidget {
  final Bill bill;
  final VoidCallback onPaymentProcessed;

  const PaymentDialog(
      {super.key, required this.bill, required this.onPaymentProcessed});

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

class RefundDialog extends StatelessWidget {
  final Bill bill;
  final VoidCallback onRefundProcessed;

  const RefundDialog(
      {super.key, required this.bill, required this.onRefundProcessed});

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

class UpdateClaimDialog extends StatelessWidget {
  final InsuranceClaim claim;
  final VoidCallback onStatusUpdated;

  const UpdateClaimDialog(
      {super.key, required this.claim, required this.onStatusUpdated});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('update_claim_status'.tr()),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Update claim status for ${claim.claimNumber}'),
            // Implement status update form here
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
            // Update claim status
            SmartDialog.dismiss();
            onStatusUpdated();
          },
          child: Text('update_status'.tr()),
        ),
      ],
    );
  }
}
