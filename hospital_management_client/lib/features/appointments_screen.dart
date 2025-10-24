// appointments_screen.dart - Updated version
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart' hide AppointmentStats;
import 'package:hospital_management_client/shared/widgets/appointments/appointment_booking_dialog.dart';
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
  int? _selectedDoctorId;

  List<Map<String, dynamic>> _availableDoctors = [];
  final List<String> _statusOptions = [
    '',
    'scheduled',
    'completed',
    'cancelled',
    'no_show'
  ];

  @override
  void initState() {
    super.initState();
    _loadAvailableDoctors();
    Future.microtask(() {
      ref.read(appointmentProvider.notifier).loadAppointments();
    });
  }

  Future<void> _loadAvailableDoctors() async {
    // Mock data - replace with actual API call
    _availableDoctors = [
      {'id': 1, 'name': 'Dr. John Smith', 'specialization': 'Cardiology'},
      {'id': 2, 'name': 'Dr. Sarah Johnson', 'specialization': 'Neurology'},
      {'id': 3, 'name': 'Dr. Michael Chen', 'specialization': 'Orthopedics'},
    ];
    setState(() {});
  }

  void _refreshAppointments() {
    Future.microtask(() {
      ref.read(appointmentProvider.notifier).loadAppointments(
            status: _selectedStatus,
            date: _selectedDate,
            doctorId: _selectedDoctorId,
          );
    });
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAppointmentForm(context, null),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: Text('book_appointment'.tr()),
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
        _buildDoctorFilter(),
        const SizedBox(width: 12),
        _buildDateFilter(),
        const SizedBox(width: 12),
        // _buildEmergencyFilter(),
      ],
    );
  }

  Widget _buildStatusFilter() {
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
          items: _statusOptions.map((status) {
            return DropdownMenuItem(
              value: status.isEmpty ? null : status,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(status.isEmpty ? 'all'.tr() : status.tr()),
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

  Widget _buildDoctorFilter() {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _selectedDoctorId,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('all_doctors'.tr()),
          ),
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('all_doctors'.tr()),
              ),
            ),
            ..._availableDoctors.map((doctor) {
              return DropdownMenuItem<int?>(
                value: doctor['id'],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(doctor['name']),
                ),
              );
            }),
          ],
          onChanged: (newValue) {
            setState(() => _selectedDoctorId = newValue);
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

  // Widget _buildEmergencyFilter() {
  //   return FilterChip(
  //     label: Text('emergency_only'.tr()),
  //     selected: _showEmergencyOnly,
  //     onSelected: (selected) {
  //       setState(() => _showEmergencyOnly = selected);
  //       _refreshAppointments();
  //     },
  //     backgroundColor: AppColors.white,
  //     selectedColor: AppColors.error.withValues(alpha: 0.2),
  //     checkmarkColor: AppColors.error,
  //   );
  // }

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
            // const SizedBox(height: 16),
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
      onEdit: (appointment) => _showAppointmentForm(context, appointment),
      onStatusChange: _updateAppointmentStatus,
    );

    return SfDataGridTheme(
      data: SfDataGridThemeData(
        headerColor: AppColors.primary.withValues(alpha: 0.1),
        sortIconColor: AppColors.primary,
      ),
      child: SfDataGrid(
        source: dataSource,
        columns: _buildDataGridColumns(isMobile),
        columnWidthMode: isMobile ? ColumnWidthMode.auto : ColumnWidthMode.fill,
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
        // width: isMobile ? 120 : 150,
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text('patient'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'doctor',
        // width: isMobile ? 120 : 150,
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text('doctor'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'date',
        // width: 100,
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text('date'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'type',
        // width: 100,
        columnWidthMode: ColumnWidthMode.fitByCellValue,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text('type'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'status',
        width: 100,
        // columnWidthMode: ColumnWidthMode.fitByColumnName,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text('status'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      GridColumn(
        columnName: 'actions',
        width: 140,
        // columnWidthMode: ColumnWidthMode.auto,
        label: Container(
          padding: const EdgeInsets.all(8),
          alignment: Alignment.center,
          child: Text('actions'.tr(), style: _getHeaderTextStyle()),
        ),
      ),
      if (!isMobile)
        GridColumn(
          columnName: 'reason',
          // width: 150,
          columnWidthMode: ColumnWidthMode.lastColumnFill,
          label: Container(
            padding: const EdgeInsets.all(8),
            alignment: Alignment.centerLeft,
            child: Text('reason'.tr(), style: _getHeaderTextStyle()),
          ),
        )
    ];
  }

  TextStyle _getHeaderTextStyle() {
    return AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
    );
  }

  // Keep the existing helper methods (_buildStatsGrid, _buildStatsShimmer, etc.)
  // from your original code...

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
      Future.microtask(() {
        _refreshAppointments();
        ref.invalidate(appointmentStatsProvider);
      });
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
              _buildDetailRow('doctor'.tr(),
                  '${appointment.medicalStaffName} (${appointment.specialization})'),
              _buildDetailRow('date'.tr(),
                  '${appointment.appointmentDate.day}/${appointment.appointmentDate.month}/${appointment.appointmentDate.year}'),
              _buildDetailRow('type'.tr(), appointment.appointmentType.tr()),
              _buildDetailRow('status'.tr(), appointment.status.tr()),
              if (appointment.reason.isNotEmpty)
                _buildDetailRow('reason'.tr(), appointment.reason),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => SmartDialog.dismiss(),
              child: Text('close'.tr()),
            ),
            FilledButton(
              onPressed: () {
                SmartDialog.dismiss();
                _showAppointmentForm(context, appointment);
              },
              child: Text('edit'.tr()),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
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
    if (newStatus == 'cancelled') {
      final confirmed = await _showConfirmationDialog(
        title: 'confirm_cancellation'.tr(),
        message: 'cancel_appointment_confirmation'
            .tr(args: [appointment.patientName]),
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

  // Responsive helper methods (keep from original code)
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
            SizedBox(width: 150, child: _buildDoctorFilter()),
            // _buildEmergencyFilter(),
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

  // Keep the existing stat card widgets from your original code...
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
          title: 'scheduled'.tr(),
          value: stats.confirmed.toString(),
          icon: Icons.schedule,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'completed'.tr(),
          value: stats.completed.toString(),
          icon: Icons.check_circle,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: "today's".tr(),
          value: stats.today.toString(),
          icon: Icons.today,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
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
      children:
      [_StatCard(
          title: 'total'.tr(),
          value: 'loading...',
          icon: Icons.calendar_today,
          color: AppColors.primary,
          gradient: AppColors.primaryGradient,
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'scheduled'.tr(),
          value: 'loading...',
          icon: Icons.schedule,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'completed'.tr(),
          value: 'loading...',
          icon: Icons.check_circle,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: "today's".tr(),
          value: 'loading...',
          icon: Icons.today,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        )]
          // List.generate(4, (index) => _StatCardShimmer(isMobile: isMobile)),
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
    return 1.8;
  }
}

class AppointmentDataSource extends DataGridSource {
  AppointmentDataSource({
    required List<Appointment> appointments,
    required this.onEdit,
    required this.onStatusChange,
  }) {
    _appointments = appointments
        .map<DataGridRow>((appointment) => DataGridRow(cells: [
              DataGridCell<String>(
                  columnName: 'patient', value: appointment.patientName),
              DataGridCell<String>(
                  columnName: 'doctor',
                  value:
                      '${appointment.medicalStaffName}\n${appointment.specialization}'),
              DataGridCell<String>(
                  columnName: 'date',
                  value:
                      '${appointment.appointmentDate.day}/${appointment.appointmentDate.month}/${appointment.appointmentDate.year}'),
              DataGridCell<String>(
                  columnName: 'type', value: appointment.appointmentType.tr()),
              DataGridCell<Widget>(
                  columnName: 'status', value: _buildStatusChip(appointment)),
              DataGridCell<Widget>(
                  columnName: 'actions',
                  value: _buildActionButtons(appointment)),
              DataGridCell<String>(
                  columnName: 'reason', value: appointment.reason),
            ]))
        .toList();
  }

  late List<DataGridRow> _appointments;
  final Function(Appointment) onEdit;
  final Function(Appointment, String) onStatusChange;

  @override
  List<DataGridRow> get rows => _appointments;

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((dataGridCell) {
      return Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(8),
        child: dataGridCell.value is Widget
            ? dataGridCell.value
            : Text(dataGridCell.value.toString()),
      );
    }).toList());
  }

  Widget _buildStatusChip(Appointment appointment) {
    Color statusColor;
    switch (appointment.status) {
      case 'scheduled':
        statusColor = AppColors.info;
      case 'completed':
        statusColor = AppColors.success;
      case 'cancelled':
        statusColor = AppColors.error;
      case 'no_show':
        statusColor = AppColors.warning;
      default:
        statusColor = AppColors.grey400;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor),
      ),
      child: Text(
        appointment.status.tr(),
        style: TextStyle(
          color: statusColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildActionButtons(Appointment appointment) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.edit, size: 18),
          onPressed: () => onEdit(appointment),
          tooltip: 'Edit',
        ),
        if (appointment.status == 'scheduled') ...[
          IconButton(
            icon: const Icon(Icons.check_circle, size: 18, color: Colors.green),
            onPressed: () => onStatusChange(appointment, 'completed'),
            tooltip: 'Mark Completed',
          ),
          IconButton(
            icon: const Icon(Icons.cancel, size: 18, color: Colors.red),
            onPressed: () => onStatusChange(appointment, 'cancelled'),
            tooltip: 'Cancel',
          ),
        ],
      ],
    );
  }
}

// Keep the existing _StatCard and _StatCardShimmer classes from your original code...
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
                const SizedBox(width: 12),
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
