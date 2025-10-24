import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/shared/widgets/patients/pagination_widget.dart';
import 'package:hospital_management_client/shared/widgets/patients/patient_actions_card.dart';
import 'package:hospital_management_client/shared/widgets/patients/patient_data_source.dart';
import 'package:hospital_management_client/shared/widgets/patients/patients_data_grid.dart';
import 'package:hospital_management_client/shared/widgets/patients/stats_grid_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Core imports
import '../../core/models/patients_model.dart';
import '../../core/providers/patients_provider.dart';
import '../../core/providers/router_provider.dart';

// Widget imports
import '../../app/theme.dart';
import '../../shared/widgets/side_menu.dart';
import '../shared/widgets/patients/patient_form_dialog.dart';
import '../shared/widgets/patients/patients_details_dialog.dart';

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});

  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Patient? _selectedPatient;
  Map<String, int> _currentStats = {};
  late PatientDataSource _patientDataSource;
  bool _isLoadingStats = false;

  @override
  void initState() {
    super.initState();
    _patientDataSource =
        PatientDataSource([], _onPatientSelected, _buildActionButtons, null);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });

    _scrollController.addListener(_scrollListener);
  }

  void _initializeData() async {
    _checkAuthState();

    setState(() {
      _isLoadingStats = true;
    });

    await Future.wait([
      ref.read(patientProvider.notifier).loadPatients(),
      _loadStats(),
    ]);

    setState(() {
      _isLoadingStats = false;
    });
  }

  Future<void> _loadStats() async {
    try {
      final stats = await ref.read(patientProvider.notifier).loadTotalStats();
      setState(() {
        _currentStats = stats;
      });
    } catch (e) {
      debugPrint('Error loading stats: $e');
    }
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      _loadMorePatients();
    }
  }

  void _loadMorePatients() {
    final patientState = ref.read(patientProvider);
    final pagination = patientState.pagination;

    if (pagination != null &&
        patientState.currentPage < pagination.pages &&
        !patientState.isLoading) {
      ref.read(patientProvider.notifier).loadPatients(
            page: patientState.currentPage + 1,
            search: patientState.searchQuery,
          );
    }
  }

  void _checkAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) {
      debugPrint('No token found - user might need to login again');
    }
  }

  void _onPatientSelected(Patient patient) {
    setState(() {
      _selectedPatient = _selectedPatient?.id == patient.id ? null : patient;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1024;
    final patientState = ref.watch(patientProvider);
    final user = ref.watch(userProvider);

    // Initialize or update data source
    if (_patientDataSource.patients != patientState.patients ||
        _patientDataSource.user != user) {
      _patientDataSource = PatientDataSource(
        patientState.patients,
        _onPatientSelected,
        _buildActionButtons,
        user,
      );
    }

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
              _buildHeader(isMobile, isTablet, user),
              SizedBox(height: _getHeaderSpacing(screenSize.height)),
              StatsGridWidget(
                currentStats: _currentStats,
                isLoading: _isLoadingStats,
                isMobile: isMobile,
                onRefreshStats: _refreshStats,
              ),
              SizedBox(height: _getGridSpacing(screenSize.height)),
              Expanded(
                child: _buildContent(
                    context, isMobile, isTablet, patientState, user),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile, bool isTablet, User? user) {
    final canCreate =
        user != null && Permissions.hasAccess(user.role, 'patients', 'create');

    return Row(
      children: [
        if (isMobile)
          IconButton(
            icon: Icon(Icons.menu,
                color: AppColors.white, size: isMobile ? 24 : 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        Expanded(
          child: Text(
            'patients'.tr(),
            style: _getTitleStyle(isMobile, isTablet),
          ),
        ),
        if (!isMobile)
          Row(
            children: [
              _buildSearchField(isMobile: false),
              const SizedBox(width: 12),
              if (canCreate) _buildAddPatientButton(isMobile: false),
            ],
          ),
      ],
    );
  }

  Widget _buildAddPatientButton({bool isMobile = false}) {
    return ElevatedButton.icon(
      onPressed: () => _showPatientForm(context, null),
      icon: Icon(Icons.person_add, size: isMobile ? 16 : 20),
      label: Text('add_patient'.tr()),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.primary,
        elevation: 2,
        padding: isMobile
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }

  Widget _buildSearchField({bool isMobile = false}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: isMobile ? double.infinity : 280,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppBorderRadius.borderRadiusLG,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          ref.read(patientProvider.notifier).searchPatients(value);
        },
        decoration: InputDecoration(
          hintText: 'search_patients'.tr(),
          hintStyle: AppTextStyles.body.copyWith(color: AppColors.grey800),
          prefixIcon: Icon(Icons.search, color: AppColors.primary),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, size: 20, color: AppColors.grey400),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(patientProvider.notifier).searchPatients('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, bool isMobile, bool isTablet,
      PatientState patientState, User? user) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(5) : const EdgeInsets.all(5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) _buildMobileHeader(patientState, user),
            if (_selectedPatient != null)
              PatientActionsCard(
                selectedPatient: _selectedPatient!,
                // onScheduleAppointment: () =>
                //     _scheduleAppointment(_selectedPatient!),
                // onAdmitToRoom: () => _admitToRoom(_selectedPatient!),
                // onBookOperation: () => _bookOperation(_selectedPatient!),
                // onAssignNurse: () => _assignNurse(_selectedPatient!),
                // onAddLabTests: () => _addLabTests(_selectedPatient!),
                onClearSelection: () => setState(() => _selectedPatient = null),
              ),
            Expanded(
              child: PatientsDataGrid(
                patientState: patientState,
                user: user,
                isMobile: isMobile,
                patientDataSource: _patientDataSource,
              ),
            ),
            if (patientState.pagination != null)
              PaginationWidget(
                pagination: patientState.pagination!,
                isMobile: isMobile,
                onPageChanged: (page) => _loadPage(page, refresh: true),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileHeader(PatientState patientState, User? user) {
    return Column(
      children: [
        _buildSearchField(isMobile: true),
        const SizedBox(height: 12),
        _buildAddPatientButton(isMobile: true),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildActionButtons(Patient patient, User? user) {
    final canView = _hasPermission(user, 'view');
    final canEdit = _hasPermission(user, 'edit');
    final canDelete = _hasPermission(user, 'delete');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canView)
          Tooltip(
            message: 'view'.tr(),
            child: IconButton(
              icon: const Icon(Icons.visibility_outlined,
                  size: 18, color: AppColors.info),
              onPressed: () => _showPatientDetails(context, patient),
            ),
          ),
        if (canEdit)
          Tooltip(
            message: 'edit'.tr(),
            child: IconButton(
              icon: const Icon(Icons.edit_outlined,
                  size: 18, color: AppColors.warning),
              onPressed: () => _showPatientForm(context, patient),
            ),
          ),
        if (canDelete)
          Tooltip(
            message: 'delete'.tr(),
            child: IconButton(
              icon:
                  Icon(Icons.delete_outlined, size: 18, color: AppColors.error),
              onPressed: () => _deletePatient(patient),
            ),
          ),
      ],
    );
  }

  void _refreshStats() async {
    setState(() {
      _isLoadingStats = true;
    });

    await _loadStats();

    setState(() {
      _isLoadingStats = false;
    });
  }

  // Action methods with SmartDialog
  // void _scheduleAppointment(Patient patient) {
  //   SmartDialog.show(
  //     builder: (context) => AlertDialog(
  //       title: Text('schedule_appointment'.tr()),
  //       content: Text('schedule_appointment_for'.tr(args: [patient.fullName])),
  //       actions: [
  //         TextButton(
  //           onPressed: () => SmartDialog.dismiss(),
  //           child: Text('cancel'.tr()),
  //         ),
  //         ElevatedButton(
  //           onPressed: () {
  //             SmartDialog.dismiss();
  //             _navigateToAppointmentScreen(patient);
  //           },
  //           child: Text('schedule'.tr()),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // void _admitToRoom(Patient patient) {
  //   SmartDialog.show(
  //     builder: (context) => AlertDialog(
  //       title: Text('admit_to_room'.tr()),
  //       content: Text('admit_patient_to_room'.tr(args: [patient.fullName])),
  //       actions: [
  //         TextButton(
  //           onPressed: () => SmartDialog.dismiss(),
  //           child: Text('cancel'.tr()),
  //         ),
  //         ElevatedButton(
  //           onPressed: () {
  //             SmartDialog.dismiss();
  //             _navigateToAdmissionScreen(patient);
  //           },
  //           child: Text('admit'.tr()),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // void _bookOperation(Patient patient) {
  //   SmartDialog.show(
  //     builder: (context) => AlertDialog(
  //       title: Text('book_operation'.tr()),
  //       content: Text('book_operation_for'.tr(args: [patient.fullName])),
  //       actions: [
  //         TextButton(
  //           onPressed: () => SmartDialog.dismiss(),
  //           child: Text('cancel'.tr()),
  //         ),
  //         ElevatedButton(
  //           onPressed: () {
  //             SmartDialog.dismiss();
  //             _navigateToOperationScreen(patient);
  //           },
  //           child: Text('book'.tr()),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // void _assignNurse(Patient patient) {
  //   SmartDialog.show(
  //     builder: (context) => AlertDialog(
  //       title: Text('assign_nurse'.tr()),
  //       content: Text('assign_nurse_to_patient'.tr(args: [patient.fullName])),
  //       actions: [
  //         TextButton(
  //           onPressed: () => SmartDialog.dismiss(),
  //           child: Text('cancel'.tr()),
  //         ),
  //         ElevatedButton(
  //           onPressed: () {
  //             SmartDialog.dismiss();
  //             _navigateToNurseAssignmentScreen(patient);
  //           },
  //           child: Text('assign'.tr()),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // void _addLabTests(Patient patient) {
  //   SmartDialog.show(
  //     builder: (context) => AlertDialog(
  //       title: Text('add_lab_tests'.tr()),
  //       content: Text('add_lab_tests_for'.tr(args: [patient.fullName])),
  //       actions: [
  //         TextButton(
  //           onPressed: () => SmartDialog.dismiss(),
  //           child: Text('cancel'.tr()),
  //         ),
  //         ElevatedButton(
  //           onPressed: () {
  //             SmartDialog.dismiss();
  //             _navigateToLabTestsScreen(patient);
  //           },
  //           child: Text('add_tests'.tr()),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Navigation methods
  // void _navigateToAppointmentScreen(Patient patient) {
  //   SmartDialog.showToast('navigating_to_appointment_screen'.tr());
  // }

  // void _navigateToAdmissionScreen(Patient patient) {
  //   SmartDialog.showToast('navigating_to_admission_screen'.tr());
  // }

  // void _navigateToOperationScreen(Patient patient) {
  //   SmartDialog.showToast('navigating_to_operation_screen'.tr());
  // }

  // void _navigateToNurseAssignmentScreen(Patient patient) {
  //   SmartDialog.showToast('navigating_to_nurse_assignment_screen'.tr());
  // }

  // void _navigateToLabTestsScreen(Patient patient) {
  //   SmartDialog.showToast('navigating_to_lab_tests_screen'.tr());
  // }

  Future<void> _deletePatient(Patient patient) async {
    SmartDialog.show(
      builder: (context) => AlertDialog(
        title: Text('delete_patient'.tr()),
        content:
            Text('delete_patient_confirmation'.tr(args: [patient.fullName])),
        actions: [
          TextButton(
            onPressed: () => SmartDialog.dismiss(),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () async {
              SmartDialog.dismiss();
              await _performDeletePatient(patient);
            },
            child: Text('delete'.tr(), style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _performDeletePatient(Patient patient) async {
    final result =
        await ref.read(patientProvider.notifier).deletePatient(patient.id);

    if (result.isSuccess) {
      setState(() => _selectedPatient = null);

      SmartDialog.show(
        builder: (context) => AlertDialog(
          title: Text('success'.tr()),
          content: Text('patient_deleted_successfully'.tr()),
          actions: [
            ElevatedButton(
              onPressed: () => SmartDialog.dismiss(),
              child: Text('ok'.tr()),
            ),
          ],
        ),
      );

      _refreshStats();
    } else {
      SmartDialog.show(
        builder: (context) => AlertDialog(
          title: Text('error'.tr()),
          content: Text(result.error),
          actions: [
            ElevatedButton(
              onPressed: () => SmartDialog.dismiss(),
              child: Text('ok'.tr()),
            ),
          ],
        ),
      );
    }
  }

  // Responsive layout methods
  EdgeInsets _getContentPadding(double screenWidth) {
    if (screenWidth < 480) return const EdgeInsets.all(8);
    if (screenWidth < 600) return const EdgeInsets.all(12);
    if (screenWidth < 1024) return const EdgeInsets.all(16);
    if (screenWidth < 1440) return const EdgeInsets.all(20);
    return const EdgeInsets.all(24);
  }

  double _getHeaderSpacing(double screenHeight) {
    if (screenHeight < 600) return 8;
    if (screenHeight < 700) return 12;
    if (screenHeight < 900) return 16;
    if (screenHeight < 1200) return 20;
    return 24;
  }

  double _getGridSpacing(double screenHeight) {
    if (screenHeight < 600) return 8;
    if (screenHeight > 600 && screenHeight < 1200) return 12;
    return 20;
  }

  TextStyle _getTitleStyle(bool isMobile, bool isTablet) {
    if (isMobile) {
      return AppTextStyles.heading1.copyWith(
        color: AppColors.white,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      );
    } else if (isTablet) {
      return AppTextStyles.headingLarge.copyWith(
        color: AppColors.white,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      );
    } else {
      return AppTextStyles.headingXLarge.copyWith(
        color: AppColors.white,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      );
    }
  }

  bool _hasPermission(User? user, String action) {
    if (user == null) return false;
    return Permissions.hasAccess(user.role, 'patients', action);
  }

  void _showPatientForm(BuildContext context, Patient? patient) {
    showDialog(
      context: context,
      builder: (context) => PatientFormDialog(patient: patient),
    );
    // .then((_) {
    //   _refreshStats();
    // });
  }

  void _showPatientDetails(BuildContext context, Patient patient) {
    showDialog(
      context: context,
      builder: (context) => PatientDetailsDialog(patient: patient),
    );
  }

  void _loadPage(int page, {bool refresh = false}) {
    ref.read(patientProvider.notifier).loadPatients(
          page: page,
          search: ref.read(patientProvider).searchQuery,
          refresh: refresh,
        );
  }
}
