import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class InsuranceClaimsTab extends ConsumerWidget {
  final BillingState billingState;
  final bool isMobile;
  final bool canUpdateInsurance;
  final VoidCallback onRefresh;

  const InsuranceClaimsTab({
    super.key,
    required this.billingState,
    required this.isMobile,
    required this.canUpdateInsurance,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      onUpdateStatus: canUpdateInsurance
          ? (claim) => _showUpdateClaimDialog(context, claim, ref)
          : null,
    );

    return SfDataGridTheme(
      data: SfDataGridThemeData(
        headerColor: AppColors.info.withValues(alpha: 0.1),
        sortIconColor: AppColors.info,
      ),
      child: SfDataGrid(
        source: dataSource,
        columns: _buildDataGridColumns(isMobile),
        columnWidthMode: isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
        gridLinesVisibility: GridLinesVisibility.both,
        headerGridLinesVisibility: GridLinesVisibility.both,
        selectionMode: SelectionMode.single,
      ),
    );
  }

  List<GridColumn> _buildDataGridColumns(bool isMobile) {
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
      if (canUpdateInsurance && !isMobile)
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

  void _showUpdateClaimDialog(BuildContext context, InsuranceClaim claim, WidgetRef ref) {
    SmartDialog.show(
      builder: (context) => UpdateClaimDialog(
        claim: claim,
        onStatusUpdated: onRefresh,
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
      color: AppColors.info,
    );
  }
}

// Update Claim Dialog
class UpdateClaimDialog extends StatelessWidget {
  final InsuranceClaim claim;
  final VoidCallback onStatusUpdated;

  const UpdateClaimDialog({
    super.key,
    required this.claim,
    required this.onStatusUpdated,
  });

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