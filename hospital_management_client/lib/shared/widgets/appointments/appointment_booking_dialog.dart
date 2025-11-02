import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';
import 'package:hospital_management_client/core/providers/medical_staff_provider.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

class AppointmentFormDialog extends ConsumerStatefulWidget {
  final Patient? patient;
  final Appointment? appointment;
  final String? appointmentType;

  const AppointmentFormDialog({
    super.key,
    this.patient,
    this.appointment,
    this.appointmentType, // null means show all types
  });

  @override
  ConsumerState<AppointmentFormDialog> createState() =>
      _AppointmentFormDialogState();
}

class _AppointmentFormDialogState extends ConsumerState<AppointmentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  Patient? _selectedPatient;
  MedicalStaff? _selectedStaff;
  String _selectedType = 'consultation';
  String? _selectedServiceType;
  String _reason = '';
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isEmergency = false;
  double _selectedServiceFee = 0.0;

  final TextEditingController _patientSearchController =
      TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  bool _isSearchingPatients = false;

  List<MedicalStaff> _availableStaff = [];
  List<Patient> _filteredPatients = [];
  List<NurseService> _nurseServices = [];
  bool _isLoadingStaff = false;
  bool _isLoadingServices = false;
  bool _isLoadingInitialData = false;

  // Determine if we should show all appointment types or just specific ones
  bool get _showAllTypes => widget.appointmentType == null;
  bool get _isEmergencyOnly => widget.appointmentType == 'emergency';
  bool get _isNurseServiceOnly => widget.appointmentType == 'nurse_service';

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() async {
    setState(() {
      _isLoadingInitialData = true;
    });

    if (widget.patient != null) {
      _selectedPatient = widget.patient;
    }

    // Set initial type based on the action that opened the dialog
    if (widget.appointmentType != null) {
      _selectedType = widget.appointmentType!;
      if (_isEmergencyOnly) {
        _isEmergency = true;
      }
    }

    if (widget.appointment != null) {
      _selectedType = widget.appointment!.type;
      _selectedServiceType = widget.appointment!.serviceType;
      _reason = widget.appointment!.reason;
      _selectedDate = widget.appointment!.appointmentDate;
      _selectedTime = _parseTime(widget.appointment!.appointmentTime);
      _isEmergency = widget.appointment!.isEmergency;
      _selectedServiceFee = widget.appointment!.serviceFee;
      _reasonController.text = _reason;

      // Load patient and staff data for existing appointment
      await _loadAppointmentData();
    } else {
      // Set default date to today and time to next available hour for new appointments
      _selectedDate = DateTime.now();
      _selectedTime =
          TimeOfDay.fromDateTime(DateTime.now().add(Duration(hours: 1)));
    }

    // Load available staff and services
    await _loadAvailableStaff();
    if (_isNurseServiceOnly || _selectedType == 'nurse_service') {
      await _loadNurseServices();
    }

    setState(() {
      _isLoadingInitialData = false;
    });

    // Initialize service fee based on initial type
    _updateServiceFee();
  }

  Future<void> _loadAppointmentData() async {
    if (widget.appointment == null) return;

    try {
      // Load patient data - fetch from API if not in local state
      Patient? patient;
      final patientsState = ref.read(patientProvider);

      // First try to find patient in local state
      try {
        patient = patientsState.patients.firstWhere(
          (p) => p.id == int.parse(widget.appointment!.patientId),
        );
      } catch (e) {
        // If not found locally, fetch from API
        debugPrint('Patient not found locally, fetching from API...');
        final patientResult =
            await ref.read(patientProvider.notifier).getPatientById(
                  int.parse(widget.appointment!.patientId),
                );

        if (patientResult.isSuccess) {
          patient = patientResult.data;
        }
      }

      if (patient != null) {
        setState(() {
          _selectedPatient = patient;
        });
      } else {
        // If still not found, create a minimal patient with available data
        setState(() {
          _selectedPatient = Patient(
            id: int.parse(widget.appointment!.patientId),
            patientId: widget.appointment!.patientId,
            fullName: 'Loading...', // Will be updated when data loads
            phone: '',
            address: '',
            hasInsurance: false,
            age: 0,
            gender: 'male',
            type: 'outpatient',
            createdAt: DateTime.now(),
          );
        });

        // Try to load all patients as fallback
        await ref.read(patientProvider.notifier).loadPatients();

        // Try again to find the patient after loading
        final updatedPatientsState = ref.read(patientProvider);
        try {
          final foundPatient = updatedPatientsState.patients.firstWhere(
            (p) => p.id == int.parse(widget.appointment!.patientId),
          );
          setState(() {
            _selectedPatient = foundPatient;
          });
        } catch (e) {
          debugPrint('Patient still not found after loading all patients');
        }
      }

      // Load staff data
      final allStaff = await ref
          .read(medicalStaffProvider.notifier)
          .loadAvailableMedicalStaff(
            staffType: widget.appointment!.type == 'nurse_service'
                ? 'nurse'
                : 'doctor',
          );

      final staff = allStaff.firstWhere(
        (s) => s.id == widget.appointment!.medicalStaffId,
        orElse: () => MedicalStaff(
          id: '',
          fullName: 'Unknown Staff',
          staffType: 'doctor',
          employeeId: '',
          isAvailable: false,
          availableDays: [],
          yearsOfExperience: 0,
          consultationFee: 0.0,
        ),
      );

      setState(() {
        _selectedStaff = staff;
      });
    } catch (e) {
      debugPrint('Error loading appointment data: $e');
      SmartDialog.showToast('Error loading appointment details');
    }
  }

  void _updateServiceFee() {
    if (_selectedType == 'nurse_service' && _selectedServiceType != null) {
      final selectedService = _nurseServices.firstWhere(
        (service) => service.serviceCode == _selectedServiceType,
        orElse: () => NurseService(
          id: '',
          serviceName: '',
          serviceCode: '',
          description: '',
          baseFee: 0.0,
          durationMinutes: 0,
          isActive: true,
        ),
      );
      setState(() {
        _selectedServiceFee = selectedService.baseFee;
      });
    } else if (_selectedStaff != null) {
      setState(() {
        _selectedServiceFee = _selectedStaff!.consultationFee;
      });
    }
  }

  TimeOfDay? _parseTime(String? timeString) {
    if (timeString == null || timeString.isEmpty) return null;
    try {
      final parts = timeString.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (e) {
      return null;
    }
  }

  Future<void> _loadAvailableStaff() async {
    setState(() {
      _isLoadingStaff = true;
    });

    try {
      final staffType = _selectedType == 'nurse_service' ? 'nurse' : 'doctor';
      final staff = await ref
          .read(medicalStaffProvider.notifier)
          .loadAvailableMedicalStaff(
            staffType: staffType,
          );

      setState(() {
        _availableStaff = staff;
        _isLoadingStaff = false;
      });

      // If we're editing and have a selected staff, ensure it's in the available list
      if (widget.appointment != null && _selectedStaff != null) {
        final existingStaff = staff.firstWhere(
          (s) => s.id == _selectedStaff!.id,
          orElse: () => _selectedStaff!,
        );
        setState(() {
          _selectedStaff = existingStaff;
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingStaff = false;
      });
      SmartDialog.showToast('failed_to_load_staff'.tr());
    }
  }

  Future<void> _loadNurseServices() async {
    if (_selectedType != 'nurse_service') return;

    setState(() {
      _isLoadingServices = true;
    });

    try {
      final services = await ref
          .read(medicalStaffProvider.notifier)
          .loadNurseServices(isActive: true);

      setState(() {
        _nurseServices = services;
        _isLoadingServices = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingServices = false;
      });
      SmartDialog.showToast('failed_to_load_services'.tr());
    }
  }

  void _searchPatients(String query) async {
    if (query.isEmpty) {
      setState(() {
        _filteredPatients = [];
        _isSearchingPatients = false;
      });
      return;
    }

    setState(() {
      _isSearchingPatients = true;
    });

    try {
      final patientsState = ref.read(patientProvider);
      final filtered = patientsState.patients.where((patient) {
        return patient.fullName.toLowerCase().contains(query.toLowerCase()) ||
            patient.patientId.toLowerCase().contains(query.toLowerCase());
      }).toList();

      setState(() {
        _filteredPatients = filtered;
        _isSearchingPatients = false;
      });
    } catch (e) {
      setState(() {
        _isSearchingPatients = false;
      });
      SmartDialog.showToast('failed_to_search_patients'.tr());
    }
  }

  void _selectPatient(Patient patient) {
    setState(() {
      _selectedPatient = patient;
      _patientSearchController.clear();
      _filteredPatients = [];
    });
  }

  void _removeSelectedPatient() {
    setState(() {
      _selectedPatient = null;
    });
  }

  void _selectStaff(MedicalStaff staff) {
    if (_isStaffAvailableToday(staff)) {
      setState(() {
        _selectedStaff = staff;
        // Update service fee when staff is selected
        if (_selectedType != 'nurse_service') {
          _selectedServiceFee = staff.consultationFee;
        }
      });
    } else {
      SmartDialog.showToast('staff_not_available_today'.tr());
    }
  }

  void _selectServiceType(NurseService service) {
    setState(() {
      _selectedServiceType = service.serviceCode;
      _selectedServiceFee = service.baseFee;
    });
  }

  bool _isStaffAvailableToday(MedicalStaff staff) {
    if (!staff.isAvailable) return false;

    final today = DateTime.now().weekday;
    final dayNames = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    final todayName = dayNames[today - 1];

    return staff.availableDays.contains(todayName);
  }

  bool _validateForm() {
    if (_selectedPatient == null) {
      SmartDialog.showToast('please_select_patient'.tr());
      return false;
    }
    if (_selectedStaff == null) {
      final staffType = _selectedType == 'nurse_service' ? 'nurse' : 'doctor';
      SmartDialog.showToast('please_select_staff'.tr(args: [staffType]));
      return false;
    }
    if (_selectedDate == null) {
      SmartDialog.showToast('please_select_date'.tr());
      return false;
    }
    if (_selectedTime == null) {
      SmartDialog.showToast('please_select_time'.tr());
      return false;
    }
    if (_selectedType == 'nurse_service' && _selectedServiceType == null) {
      SmartDialog.showToast('please_select_service_type'.tr());
      return false;
    }
    return true;
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_validateForm()) return;

    // Prepare appointment data - REMOVED BILLING-RELATED FIELDS
    final appointmentData = {
      if (widget.appointment != null) 'id': widget.appointment!.id,
      'patient_id': _selectedPatient!.id,
      'medical_staff_id': _selectedStaff!.id,
      'appointment_date': _selectedDate!.toIso8601String().split('T')[0],
      'appointment_time':
          '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
      'type': _selectedType,
      'service_type': _selectedServiceType,
      'reason': _reason,
      'is_emergency': _isEmergencyOnly ? _isEmergency : false,
      // Note: service_fee is now calculated on the backend based on staff/service type
    };

    debugPrint('📦 Sending appointment data: $appointmentData');

    SmartDialog.showLoading(
      msg: widget.appointment == null
          ? 'creating_appointment'.tr()
          : 'updating_appointment'.tr(),
    );

    try {
      final result = widget.appointment == null
          ? await ref
              .read(appointmentProvider.notifier)
              .createAppointment(appointmentData)
          : await ref.read(appointmentProvider.notifier).updateAppointment(
              int.parse(widget.appointment!.id), appointmentData);

      SmartDialog.dismiss();

      if (result.isSuccess && mounted) {
        SmartDialog.showToast(
          widget.appointment == null
              ? 'appointment_created_successfully'.tr() // UPDATED MESSAGE
              : 'appointment_updated_successfully'.tr(),
        );
        Navigator.of(context).pop(true);
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast(
        widget.appointment == null
            ? 'error_creating_appointment'.tr()
            : 'error_updating_appointment'.tr(),
      );
    }
  }

  // ADDED: Date and time selection methods
  // Future<void> _selectDate() async {
  //   final DateTime? picked = await showDatePicker(
  //     context: context,
  //     initialDate: _selectedDate ?? DateTime.now(),
  //     firstDate: DateTime.now(),
  //     lastDate: DateTime.now().add(const Duration(days: 365)),
  //   );
  //   if (picked != null && picked != _selectedDate) {
  //     setState(() {
  //       _selectedDate = picked;
  //     });
  //   }
  // }

  // Future<void> _selectTime() async {
  //   final TimeOfDay? picked = await showTimePicker(
  //     context: context,
  //     initialTime: _selectedTime ?? TimeOfDay.now(),
  //   );
  //   if (picked != null && picked != _selectedTime) {
  //     setState(() {
  //       _selectedTime = picked;
  //     });
  //   }
  // }

  List<Map<String, dynamic>> _getAppointmentTypes() {
    if (_isEmergencyOnly) {
      return [
        {
          'value': 'emergency',
          'label': 'emergency',
          'fee': 0.0,
          'icon': Icons.emergency,
          'color': AppColors.error
        },
      ];
    } else if (_isNurseServiceOnly) {
      return [
        {
          'value': 'nurse_service',
          'label': 'nurse_service',
          'fee': 0.0,
          'icon': Icons.local_hospital,
          'color': AppColors.warning
        },
      ];
    } else {
      // Show all types
      return [
        {
          'value': 'consultation',
          'label': 'consultation',
          'fee': 0.0,
          'icon': Icons.medical_services,
          'color': AppColors.info
        },
        // {
        //   'value': 'checkup',
        //   'label': 'check_up',
        //   'fee': 0.0,
        //   'icon': Icons.health_and_safety,
        //   'color': AppColors.success
        // },
        {
          'value': 'follow_up',
          'label': 'follow_up',
          'fee': 0.0,
          'icon': Icons.update,
          'color': AppColors.primary
        },
        {
          'value': 'nurse_service',
          'label': 'nurse_service',
          'fee': 0.0,
          'icon': Icons.local_hospital,
          'color': AppColors.warning
        },
        {
          'value': 'emergency',
          'label': 'emergency',
          'fee': 0.0,
          'icon': Icons.emergency,
          'color': AppColors.error
        },
      ];
    }
  }

  void _onAppointmentTypeChanged(String newType) {
    setState(() {
      _selectedType = newType;
      _selectedStaff = null;
      _selectedServiceType = null;
      _selectedServiceFee = 0.0;
      _availableStaff = [];
    });

    _loadAvailableStaff();

    if (newType == 'nurse_service') {
      _loadNurseServices();
    }
  }

  String _getDialogTitle() {
    if (_isEmergencyOnly) {
      return 'emergency_appointment'.tr();
    } else if (_isNurseServiceOnly) {
      return 'schedule_nurse_service'.tr();
    } else {
      return widget.appointment == null
          ? 'book_appointment'.tr()
          : 'edit_appointment'.tr();
    }
  }

  IconData _getDialogIcon() {
    if (_isEmergencyOnly) {
      return Icons.emergency;
    } else if (_isNurseServiceOnly) {
      return Icons.local_hospital;
    } else {
      return Icons.calendar_today;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInitialData) {
      return Dialog(
        child: Container(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LoadingAnimationWidget.threeRotatingDots(
                color: AppColors.primary,
                size: 40,
              ),
              const SizedBox(height: 16),
              Text('loading_appointment_details'.tr()),
            ],
          ),
        ),
      );
    }

    final isNurseService = _selectedType == 'nurse_service';
    final staffTypeName = isNurseService ? 'nurse' : 'doctor';
    final appointmentTypes = _getAppointmentTypes();

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      child: Container(
        width: 850,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(24),
        // alignment: Alignment.center,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.patient == null) _buildPatientSearch(),
                      if (widget.patient != null) _buildPatientCard(),
                      const SizedBox(height: 15),

                      // Only show appointment type selection if we're not in a specific mode
                      if (_showAllTypes) ...[
                        _buildAppointmentTypeSelection(appointmentTypes),
                        const SizedBox(height: 15),
                      ],

                      // ADDED: Date and Time Selection
                      // _buildDateTimeSelection(),
                      // const SizedBox(height: 15),

                      if (isNurseService) _buildNurseServiceSelection(),
                      if (isNurseService) const SizedBox(height: 15),
                      _buildStaffSelection(staffTypeName),
                      const SizedBox(height: 15),
                      _buildServiceFeeDisplay(),
                      const SizedBox(height: 10),
                      _buildReasonField(),
                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  // ADDED: Date and Time Selection Widget
  // Widget _buildDateTimeSelection() {
  //   return Row(
  //     children: [
  //       Expanded(
  //         child: Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Text(
  //               'date'.tr(),
  //               style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
  //             ),
  //             const SizedBox(height: 8),
  //             OutlinedButton(
  //               onPressed: _selectDate,
  //               style: OutlinedButton.styleFrom(
  //                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  //                 shape: RoundedRectangleBorder(
  //                   borderRadius: AppBorderRadius.borderRadiusMD,
  //                 ),
  //               ),
  //               child: Row(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   Icon(Icons.calendar_today, size: 20, color: AppColors.primary),
  //                   const SizedBox(width: 8),
  //                   Text(
  //                     _selectedDate != null
  //                         ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
  //                         : 'select_date'.tr(),
  //                     style: AppTextStyles.body,
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //       const SizedBox(width: 16),
  //       Expanded(
  //         child: Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Text(
  //               'time'.tr(),
  //               style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
  //             ),
  //             const SizedBox(height: 8),
  //             OutlinedButton(
  //               onPressed: _selectTime,
  //               style: OutlinedButton.styleFrom(
  //                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  //                 shape: RoundedRectangleBorder(
  //                   borderRadius: AppBorderRadius.borderRadiusMD,
  //                 ),
  //               ),
  //               child: Row(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   Icon(Icons.access_time, size: 20, color: AppColors.primary),
  //                   const SizedBox(width: 8),
  //                   Text(
  //                     _selectedTime != null
  //                         ? _selectedTime!.format(context)
  //                         : 'select_time'.tr(),
  //                     style: AppTextStyles.body,
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildServiceFeeDisplay() {
    if (_selectedServiceFee <= 0) return const SizedBox();

    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: .1),
          borderRadius: AppBorderRadius.borderRadiusMD,
          border: Border.all(color: AppColors.success),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.attach_money, size: 24, color: AppColors.success),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'estimated_service_fee'.tr(), // UPDATED LABEL
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_selectedServiceFee.toStringAsFixed(2)} SDG',
                  style: AppTextStyles.heading3.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (_selectedType == 'nurse_service' &&
                _selectedServiceType != null) ...[
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: .1),
                  borderRadius: AppBorderRadius.borderRadiusMD,
                ),
                child: Text(
                  _nurseServices
                      .firstWhere(
                        (service) =>
                            service.serviceCode == _selectedServiceType,
                        orElse: () => NurseService(
                          id: '',
                          serviceName: 'Unknown Service',
                          serviceCode: '',
                          description: '',
                          baseFee: 0.0,
                          durationMinutes: 0,
                          isActive: true,
                        ),
                      )
                      .serviceName,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: .1),
            borderRadius: AppBorderRadius.borderRadiusLG,
          ),
          child: Icon(_getDialogIcon(), color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _getDialogTitle(),
            style: AppTextStyles.heading2.copyWith(color: AppColors.primary),
          ),
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.grey200,
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
            child: const Icon(Icons.close, size: 20),
          ),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'close'.tr(),
        ),
      ],
    );
  }

  Widget _buildPatientSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_patient'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (_selectedPatient != null)
          _buildPatientCard()
        else
          _buildSearchField(),
      ],
    );
  }

  Widget _buildSearchField() {
    return Column(
      children: [
        TextFormField(
          controller: _patientSearchController,
          decoration: InputDecoration(
            hintText: 'search_patient_name_id'.tr(),
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onChanged: _searchPatients,
        ),
        if (_isSearchingPatients)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: CircularProgressIndicator(),
          ),
        if (_filteredPatients.isNotEmpty) _buildPatientList(),
      ],
    );
  }

  Widget _buildPatientList() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppBorderRadius.borderRadiusMD,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 200),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _filteredPatients.length,
        itemBuilder: (context, index) {
          final patient = _filteredPatients[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: .1),
              child: Icon(Icons.person, color: AppColors.primary),
            ),
            title: Text(patient.fullName),
            subtitle: Text(
                'ID: ${patient.patientId} • ${patient.age} years • ${patient.gender.tr()}'),
            onTap: () => _selectPatient(patient),
          );
        },
      ),
    );
  }

  Widget _buildPatientCard() {
    final patient = _selectedPatient ?? widget.patient;
    if (patient == null) return const SizedBox();

    return Card(
      elevation: 2,
      color: AppColors.grey50,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusMD,
        side: BorderSide(color: AppColors.grey200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: .1),
              child: Icon(Icons.person, color: AppColors.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patient.fullName,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'ID: ${patient.patientId} • ${patient.age} years • ${patient.gender.tr()}',
                    style: AppTextStyles.caption,
                  ),
                  if (patient.phone.isNotEmpty)
                    Text(
                      patient.phone,
                      style: AppTextStyles.caption,
                    ),
                ],
              ),
            ),
            if (widget.patient == null)
              IconButton(
                icon: Icon(
                  Icons.close,
                  color: AppColors.error,
                  size: 20,
                ),
                onPressed: _removeSelectedPatient,
                tooltip: 'remove_patient'.tr(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentTypeSelection(List<Map<String, dynamic>> types) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'appointment_type'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: types.map((type) {
            final isSelected = _selectedType == type['value'];

            return FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : (type['color'] as Color).withValues(alpha: .1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      type['icon'] as IconData,
                      size: 20,
                      color: isSelected
                          ? type['color'] as Color
                          : type['color'] as Color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    type['label']!.toString().tr(),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : type['color'] as Color,
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  _onAppointmentTypeChanged(type['value']!.toString());
                }
              },
              backgroundColor: Colors.white,
              selectedColor: type['color'] as Color,
              checkmarkColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: AppBorderRadius.borderRadiusLG,
                side: BorderSide(
                  color:
                      isSelected ? (type['color'] as Color) : AppColors.grey400,
                  width: isSelected ? 2 : 1,
                ),
              ),
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: .1),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNurseServiceSelection() {
    if (_selectedType != 'nurse_service') return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_nurse_service'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (_isLoadingServices)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 8),
                  Text('loading_services'.tr()),
                ],
              ),
            ),
          )
        else if (_nurseServices.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: AppBorderRadius.borderRadiusMD,
              border: Border.all(color: AppColors.grey200),
            ),
            child: Column(
              children: [
                Icon(Icons.local_hospital_outlined,
                    size: 48, color: AppColors.grey400),
                const SizedBox(height: 8),
                Text(
                  'no_services_available'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: AppColors.grey600),
                ),
              ],
            ),
          )
        else
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: _nurseServices.map((service) {
                final isSelected = _selectedServiceType == service.serviceCode;

                return InkWell(
                  borderRadius: AppBorderRadius.borderRadiusLG,
                  onTap: () => _selectServiceType(service),
                  child: Container(
                    alignment: Alignment.center,
                    width: 180,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: .1)
                          : Colors.white,
                      borderRadius: AppBorderRadius.borderRadiusLG,
                      border: Border.all(
                        color:
                            isSelected ? AppColors.primary : AppColors.grey400,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.medical_services,
                              size: 20,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.grey600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                service.serviceName,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.grey800,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                                size: 20,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          service.description,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.grey600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: .1),
                                borderRadius: AppBorderRadius.borderRadiusMD,
                              ),
                              child: Text(
                                '${service.baseFee.toStringAsFixed(0)} SDG',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: .1),
                                borderRadius: AppBorderRadius.borderRadiusMD,
                              ),
                              child: Text(
                                '${service.durationMinutes} min',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.info,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildStaffSelection(String staffTypeName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_available_staff'.tr(args: [staffTypeName.tr()]),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (_isLoadingStaff)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 8),
                  Text('loading_available_staff'.tr()),
                ],
              ),
            ),
          )
        else if (_availableStaff.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: AppBorderRadius.borderRadiusMD,
              border: Border.all(color: AppColors.grey200),
            ),
            child: Column(
              children: [
                Icon(Icons.people_outline, size: 48, color: AppColors.grey400),
                const SizedBox(height: 8),
                Text(
                  'no_staff_available'.tr(args: [staffTypeName.tr()]),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: AppColors.grey600),
                ),
                const SizedBox(height: 8),
                Text(
                  'try_different_date'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          )
        else
          Center(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _availableStaff.map((staff) {
                final isSelected = _selectedStaff?.id == staff.id;
                final isAvailableToday = _isStaffAvailableToday(staff);

                return _StaffCard(
                  staff: staff,
                  isSelected: isSelected,
                  onTap: () => _selectStaff(staff),
                  isAvailableToday: isAvailableToday,
                  isNurseService: _selectedType == 'nurse_service',
                );
              }).toList(),
            ),
          )
      ],
    );
  }

  Widget _buildReasonField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'reason_notes'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _reasonController,
          decoration: InputDecoration(
            hintText: 'enter_reason_optional'.tr(),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
            alignLabelWithHint: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          maxLines: 3,
          onChanged: (value) => setState(() => _reason = value),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
          ),
          child: Text('cancel'.tr()),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: _submitForm,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
          ),
          child: Text(
            widget.appointment == null
                ? 'confirm_booking'.tr()
                : 'update_appointment'.tr(),
          ),
        ),
      ],
    );
  }
}

class _StaffCard extends StatelessWidget {
  final MedicalStaff staff;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isAvailableToday;
  final bool isNurseService;

  const _StaffCard({
    required this.staff,
    required this.isSelected,
    required this.onTap,
    required this.isAvailableToday,
    required this.isNurseService,
  });

  String _getAvailableDaysText() {
    if (staff.availableDays.isEmpty) return 'no_available_days'.tr();

    final dayOrder = {
      'monday': 1,
      'tuesday': 2,
      'wednesday': 3,
      'thursday': 4,
      'friday': 5,
      'saturday': 6,
      'sunday': 7,
    };

    final sortedDays = staff.availableDays.toList()
      ..sort((a, b) => (dayOrder[a] ?? 8).compareTo(dayOrder[b] ?? 8));

    final displayNames = sortedDays.map((day) {
      switch (day.toLowerCase()) {
        case 'monday':
          return 'monday'.tr();
        case 'tuesday':
          return 'tuesday'.tr();
        case 'wednesday':
          return 'wednesday'.tr();
        case 'thursday':
          return 'thursday'.tr();
        case 'friday':
          return 'friday'.tr();
        case 'saturday':
          return 'saturday'.tr();
        case 'sunday':
          return 'sunday'.tr();
        default:
          return day;
      }
    }).toList();

    return displayNames.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppBorderRadius.borderRadiusXL,
      onTap: isAvailableToday ? onTap : null,
      child: Opacity(
        opacity: isAvailableToday ? 1.0 : 0.6,
        child: Container(
          width: 250,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: .1)
                : Colors.white,
            borderRadius: AppBorderRadius.borderRadiusXL,
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isAvailableToday ? AppColors.grey400 : AppColors.grey400),
              width: isSelected ? 3 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isSelected ? .15 : .08),
                blurRadius: isSelected ? 12 : 6,
                offset: const Offset(0, 3),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      staff.isDoctor
                          ? Icons.medical_services
                          : Icons.local_hospital,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          staff.fullName,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.grey800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (staff.specialization != null &&
                            staff.specialization!.isNotEmpty)
                          Text(
                            staff.specialization!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.grey600,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check,
                          size: 18, color: Colors.white),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: 230,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Availability status
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: isAvailableToday
                            ? AppColors.success.withValues(alpha: .1)
                            : AppColors.error.withValues(alpha: .1),
                        borderRadius: AppBorderRadius.borderRadiusMD,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAvailableToday ? Icons.schedule : Icons.block,
                            size: 18,
                            color: isAvailableToday
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            isAvailableToday
                                ? 'available'.tr()
                                : 'unavailable'.tr(),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isAvailableToday
                                  ? AppColors.success
                                  : AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Show fee only for non-nurse services or doctors
                    if (!isNurseService && staff.isDoctor)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: .1),
                          borderRadius: AppBorderRadius.borderRadiusMD,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.attach_money,
                                size: 18, color: AppColors.info),
                            Text(
                              '${staff.consultationFee.toStringAsFixed(0)} SDG',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.info,
                              ),
                            )
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // Available days list (only show if not available today but has available days)
              if (!isAvailableToday && staff.availableDays.isNotEmpty) ...[
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: .1),
                      borderRadius: AppBorderRadius.borderRadiusMD,
                    ),
                    child: Text(
                      _getAvailableDaysText(),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
