
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:hospital_management_client/shared/widgets/patients/patient_data_source.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import '../../../app/theme.dart';
import '../../../core/providers/patients_provider.dart';

class PatientsDataGrid extends StatelessWidget {
  final PatientState patientState;
  final User? user;
  final bool isMobile;
  final PatientDataSource patientDataSource;

  const PatientsDataGrid({
    super.key,
    required this.patientState,
    required this.user,
    required this.isMobile,
    required this.patientDataSource,
  });

  @override
  Widget build(BuildContext context) {
    if (patientState.isLoading && patientState.patients.isEmpty) {
      return _buildLoadingState();
    }

    if (patientState.patients.isEmpty) {
      return _buildEmptyState();
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.all(color: AppColors.grey200),
      ),
      child: SfDataGrid(
        source: patientDataSource,
        columns: _buildGridColumns(isMobile,context),
        selectionMode: SelectionMode.single,
        gridLinesVisibility: GridLinesVisibility.both,
        headerGridLinesVisibility: GridLinesVisibility.both,
        headerRowHeight: 60,
        rowHeight: 50,
        columnWidthMode:
            isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
        allowSorting: false,
        allowFiltering: false,
        allowEditing: false,
        allowColumnsDragging: false,
        allowColumnsResizing: false,
        loadMoreViewBuilder:
            (BuildContext context, LoadMoreRows loadMoreRows) {
          return FutureBuilder<void>(
            future: loadMoreRows(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  height: 60,
                  alignment: Alignment.center,
                  child: LoadingAnimationWidget.threeRotatingDots(
                    color: AppColors.primary,
                    size: 40,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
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
            'loading_patients'.tr(),
            style: AppTextStyles.body.copyWith(color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outlined, size: 64, color: AppColors.grey400),
          const SizedBox(height: 16),
          Text(
            'no_patients_found'.tr(),
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
          ),
          const SizedBox(height: 8),
          Text(
            'try_adding_patients'.tr(),
            style: AppTextStyles.body.copyWith(color: AppColors.grey400),
          ),
        ],
      ),
    );
  }

  List<GridColumn> _buildGridColumns(bool isMobile,BuildContext context) {
    return [
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        columnName: 'patient_id',
        // width: 110,
        minimumWidth: 100,
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: _buildGridHeader('patient_id'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'full_name',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        minimumWidth: MediaQuery.sizeOf(context).width*0.15,
        label: _buildGridHeader('full_name'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'phone',
        width: MediaQuery.sizeOf(context).width*0.10,
        // columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: _buildGridHeader('phone'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'gender',
        width: 75,
        // columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: _buildGridHeader('gender'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'type',
        width: 95,
        // columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: _buildGridHeader('type'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'age',
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: _buildGridHeader('age'.tr()),
      ),
      GridColumn(
        allowEditing: false,
        allowFiltering: false,
        allowSorting: false,
        columnName: 'actions',
        width: 140,
        columnWidthMode: ColumnWidthMode.fill,
        label: _buildGridHeader('actions'.tr()),
      ),
      if (!isMobile)
        GridColumn(
          allowEditing: false,
          allowFiltering: false,
          columnName: 'created_at',
          columnWidthMode: ColumnWidthMode.lastColumnFill,
          label: _buildGridHeader('created_at'.tr()),
        ),
    ];
  }

  Widget _buildGridHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      alignment: AlignmentDirectional.center,
      child: Text(
        text,
        style: AppTextStyles.bodySmall.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.black,
        ),
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start, // This will automatically handle RTL/LTR
      ),
    );
  }
}
