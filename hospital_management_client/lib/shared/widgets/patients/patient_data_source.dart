import 'package:flutter/material.dart';
import 'package:hospital_management_client/core/providers/router_provider.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../app/theme.dart';
import '../../../core/models/patients_model.dart';

class PatientDataSource extends DataGridSource {
  PatientDataSource(
    List<Patient> patients,
    this.onPatientSelected,
    this.buildActionButtons,
    this.user,
  ) {
    _patients = patients;
    buildDataGridRows();
  }

  List<Patient> _patients = [];
  final Function(Patient) onPatientSelected;
  final Widget Function(Patient, User?) buildActionButtons;
  final User? user;
  List<DataGridRow> _dataGridRows = [];
  int _selectedRowIndex = -1;

  @override
  List<DataGridRow> get rows => _dataGridRows;

  List<Patient> get patients => _patients;

  set patients(List<Patient> value) {
    _patients = value;
    buildDataGridRows();
    notifyListeners();
  }

  void buildDataGridRows() {
    _dataGridRows = _patients.map<DataGridRow>((patient) {
      return DataGridRow(
        cells: [
          DataGridCell<String>(
              columnName: 'patient_id', value: patient.patientId),
          DataGridCell<String>(
              columnName: 'full_name', value: patient.fullName),
          DataGridCell<String>(columnName: 'phone', value: patient.phone),
          DataGridCell<String>(columnName: 'gender', value: patient.gender),
          DataGridCell<String>(columnName: 'type', value: patient.type),
          DataGridCell<int>(columnName: 'age', value: patient.age),
          DataGridCell<Widget>(columnName: 'actions', value: const SizedBox()),
          DataGridCell<String>(
              columnName: 'created_at', value: _formatDate(patient.createdAt)),
        ],
      );
    }).toList();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final int rowIndex = _dataGridRows.indexOf(row);
    if (rowIndex < 0 || rowIndex >= _patients.length) return null;

    final Patient patient = _patients[rowIndex];
    final bool isSelected = rowIndex == _selectedRowIndex;

    return DataGridRowAdapter(
      color: isSelected
          ? AppColors.primary.withValues(alpha: 0.2)
          : Colors.transparent,
      cells: row.getCells().map<Widget>((dataGridCell) {
        return Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _buildCellContent(dataGridCell, patient, rowIndex),
        );
      }).toList(),
    );
  }

  Widget _buildCellContent(
      DataGridCell dataGridCell, Patient patient, int rowIndex) {
    switch (dataGridCell.columnName) {
      case 'gender':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _getGenderColor(dataGridCell.value),
            borderRadius: AppBorderRadius.borderRadiusSM,
          ),
          child: Text(
            _getGenderText(dataGridCell.value.toString()),
            style: AppTextStyles.caption.copyWith(color: AppColors.white),
          ),
        );
      case 'type':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _getTypeColor(dataGridCell.value),
            borderRadius: AppBorderRadius.borderRadiusSM,
          ),
          child: Text(
            _getTypeText(dataGridCell.value.toString()),
            style: AppTextStyles.caption.copyWith(color: AppColors.white),
          ),
        );
      case 'actions':
        return buildActionButtons(patient, user);
      default:
        return GestureDetector(
          onTap: () => _handleRowSelection(rowIndex),
          child: Text(
            dataGridCell.value.toString(),
            style: AppTextStyles.body.copyWith(fontSize: 14),
            overflow: TextOverflow.ellipsis,
          ),
        );
    }
  }

  void _handleRowSelection(int rowIndex) {
    if (rowIndex >= 0 && rowIndex < _patients.length) {
      _selectedRowIndex = _selectedRowIndex == rowIndex ? -1 : rowIndex;
      notifyListeners();

      if (_selectedRowIndex != -1) {
        onPatientSelected(_patients[_selectedRowIndex]);
      } else {
        onPatientSelected(_patients[rowIndex]);
      }
    }
  }

  String _getGenderText(String gender) {
    switch (gender) {
      case 'male':
        return 'male'.tr();
      case 'female':
        return 'female'.tr();
      case 'other':
        return 'other'.tr();
      default:
        return gender;
    }
  }

  String _getTypeText(String type) {
    switch (type) {
      case 'inpatient':
        return 'inpatient'.tr();
      case 'outpatient':
        return 'outpatient'.tr();
      case 'emergency':
        return 'emergency'.tr();
      default:
        return type;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'inpatient':
        return AppColors.info;
      case 'outpatient':
        return AppColors.success;
      case 'emergency':
        return AppColors.error;
      default:
        return AppColors.grey400;
    }
  }

  Color _getGenderColor(String gender) {
    switch (gender) {
      case 'male':
        return AppColors.info;
      case 'female':
        return AppColors.secondary;
      case 'other':
        return AppColors.warning;
      default:
        return AppColors.grey400;
    }
  }
}