import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:hospital_management_client/shared/widgets/billing/supporting_widgets.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class BillsTab extends ConsumerWidget {
  final BillingState billingState;
  final bool isMobile;
  final bool canProcessPayment;
  final bool canProcessRefund;
  final bool canEditBills;
  final String? currentUserRole;
  final VoidCallback onRefresh;

  const BillsTab({
    super.key,
    required this.billingState,
    required this.isMobile,
    required this.canProcessPayment,
    required this.canProcessRefund,
    required this.canEditBills,
    required this.currentUserRole,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (billingState.isLoading && billingState.bills.isEmpty) {
      return _buildLoadingState('loading_bills'.tr());
    }

    if (billingState.bills.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildAppointmentsCards(ref),
          const SizedBox(height: 10),
          _buildEmptyState(
            icon: Icons.receipt_long,
            title: 'no_bills_found'.tr(),
            subtitle: 'no_bills_available'.tr(),
          ),
        ],
      );
    }

    final dataSource = BillDataSource(
      bills: billingState.bills,
      onViewDetails: (bill) => _showBillDetails(context, bill, ref),
      onProcessPayment: canProcessPayment
          ? (bill) => _showPaymentDialog(context, bill, ref)
          : null,
      onProcessRefund: canProcessRefund
          ? (bill) => _showRefundDialog(context, bill, ref)
          : null,
      onEditBill:
          canEditBills ? (bill) => _showEditBillDialog(bill, ref) : null,
      currentUserRole: currentUserRole,
    );

    return Column(
      children: [
        _buildAppointmentsCards(ref),
        const SizedBox(height: 10),
        Expanded(
          child: SfDataGridTheme(
            data: SfDataGridThemeData(
              headerColor: AppColors.primary.withValues(alpha: 0.1),
              sortIconColor: AppColors.primary,
            ),
            child: SfDataGrid(
              source: dataSource,
              columns: _buildDataGridColumns(isMobile),
              columnWidthMode:
                  isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
              gridLinesVisibility: GridLinesVisibility.both,
              headerGridLinesVisibility: GridLinesVisibility.both,
              selectionMode: SelectionMode.single,
              onCellTap: (details) {
                if (details.rowColumnIndex.rowIndex > 0) {
                  final bill =
                      billingState.bills[details.rowColumnIndex.rowIndex - 1];
                  _showBillDetails(context, bill, ref);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentsCards(WidgetRef ref) {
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
            snapshot.data!.data!.isEmpty) {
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
                    itemCount: appointments.data!.length,
                    itemBuilder: (context, index) {
                      final appointment = appointments.data![index];
                      return _AppointmentCard(
                        appointment: appointment,
                        onTap: () =>
                            _showAppointmentActionDialog(appointment, ref),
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

  void _showAppointmentActionDialog(Appointment appointment, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => AppointmentActionDialog(
        appointment: appointment,
        onRefresh: onRefresh,
      ),
    );
  }

  void _showBillDetails(BuildContext context, Bill bill, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => BillDetailsDialog(
        bill: bill,
        canProcessPayment: canProcessPayment,
        canProcessRefund: canProcessRefund,
        canEditBills: canEditBills,
        onRefresh: onRefresh,
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, Bill bill, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => PaymentDialog(
        bill: bill,
        onPaymentProcessed: onRefresh,
      ),
    );
  }

  void _showRefundDialog(BuildContext context, Bill bill, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => RefundDialog(
        bill: bill,
        onRefundProcessed: onRefresh,
      ),
    );
  }

  void _showEditBillDialog(Bill bill, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => EditBillDialog(
        bill: bill,
        onBillUpdated: onRefresh,
      ),
    );
  }

  List<GridColumn> _buildDataGridColumns(bool isMobile) {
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

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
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

  TextStyle _getHeaderTextStyle() {
    return AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
    );
  }
}

// Appointment Card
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

// Data Sources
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
