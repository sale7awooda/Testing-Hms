// ignore_for_file: unused_field

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/models/common_models.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:hospital_management_client/shared/widgets/billing/bills_tab.dart';
import 'package:hospital_management_client/shared/widgets/billing/insurance_claims_tab.dart';
import 'package:hospital_management_client/shared/widgets/billing/reports_tab.dart';
import 'package:hospital_management_client/shared/widgets/billing/supporting_widgets.dart';
import 'package:hospital_management_client/shared/widgets/billing/treasury_tab.dart';
import 'package:hospital_management_client/shared/widgets/side_menu.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';
  String _selectedPaymentMethod = '';
  final String _selectedDateRange = '';
  int _currentTab = 0;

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
    _initializeData();
  }

  void _initializeData() {
    Future.microtask(() {
      ref.read(billingProvider.notifier).loadBills();
      ref.read(billingProvider.notifier).loadInsuranceClaims();
    });
  }

  void _refreshData() {
    ref.read(billingProvider.notifier).loadBills(
          status: _selectedStatus,
          paymentMethod: _selectedPaymentMethod,
        );
    if (_currentTab == 1) {
      ref.read(billingProvider.notifier).loadInsuranceClaims();
    }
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
        return BillsTab(
          billingState: billingState,
          isMobile: isMobile,
          canProcessPayment: _canProcessPayment,
          canProcessRefund: _canProcessRefund,
          canEditBills: _canEditBills,
          currentUserRole: _currentUserRole,
          onRefresh: _refreshData,
        );
      case 1:
        return InsuranceClaimsTab(
          billingState: billingState,
          isMobile: isMobile,
          canUpdateInsurance: _canUpdateInsurance,
          onRefresh: _refreshData,
        );
      case 2:
        return TreasuryTab(
          billingState: billingState,
          isMobile: isMobile,
        );
      case 3:
        return ReportsTab(
          isMobile: isMobile,
        );
      default:
        return BillsTab(
          billingState: billingState,
          isMobile: isMobile,
          canProcessPayment: _canProcessPayment,
          canProcessRefund: _canProcessRefund,
          canEditBills: _canEditBills,
          currentUserRole: _currentUserRole,
          onRefresh: _refreshData,
        );
    }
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
                if (appointments.data!.isEmpty) {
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
                  itemCount: appointments.data?.length,
                  itemBuilder: (context, index) {
                    final appointment = appointments.data?[index];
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
                            _getAppointmentIcon(appointment!.type),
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

  void _showCompletePaymentDialog(Appointment appointment) {
    SmartDialog.show(
      builder: (context) => CompletePaymentDialog(
        appointment: appointment,
        onPaymentProcessed: _refreshData,
      ),
    );
  }

  void _showManualBillDialog({int? patientId}) {
    SmartDialog.show(
      builder: (context) => ManualBillDialog(
        onBillCreated: _refreshData,
        initialPatientId: patientId,
      ),
    );
  }

  // Helper methods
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

  Widget _buildStatsGrid(ApiResult<BillingStats> stats, bool isMobile) {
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
          value: '${stats.data?.totalRevenue.toStringAsFixed(0)??0} SDG',
          icon: Icons.attach_money,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'today_revenue'.tr(),
          value: '${stats.data?.todayRevenue.toStringAsFixed(0)??0} SDG',
          icon: Icons.today,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'pending_bills'.tr(),
          value: (stats.data?.pending.count ?? 0).toString(),
          icon: Icons.pending,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'overdue_bills'.tr(),
          value: (stats.data?.overdue.count ?? 0).toString(),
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

// Stat Cards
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
