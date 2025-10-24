// shared/widgets/appointments/appointment_form_dialog.dart - COMPLETELY REFACTORED
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/models/medical_professionals_model.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import 'package:hospital_management_client/core/providers/appointment_provider.dart';
import 'package:hospital_management_client/app/theme.dart';

class AppointmentFormDialog extends ConsumerStatefulWidget {
  final Patient? patient;
  final Appointment? appointment;
  final String? appointmentType;

  const AppointmentFormDialog({
    super.key,
    this.patient,
    this.appointment,
    this.appointmentType = 'consultation',
  });

  @override
  ConsumerState<AppointmentFormDialog> createState() => _AppointmentFormDialogState();
}

class _AppointmentFormDialogState extends ConsumerState<AppointmentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  Patient? _selectedPatient;
  String? _selectedStaffId;
  String _selectedType = 'consultation';
  String _reason = '';
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isEmergency = false;

  final TextEditingController _patientSearchController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  bool _isSearchingPatients = false;

  List<MedicalStaff> _availableStaff = [];
  List<Patient> _filteredPatients = [];
  bool _isLoadingStaff = false;

  @override
  void initState() {
    super.initState();
    _initializeForm();
    _loadAvailableStaff();
  }

  void _initializeForm() {
    if (widget.patient != null) {
      _selectedPatient = widget.patient;
    }

    if (widget.appointmentType != null) {
      _selectedType = widget.appointmentType!;
    }

    if (widget.appointment != null) {
      _selectedType = widget.appointment!.appointmentType;
      _reason = widget.appointment!.reason;
      _selectedDate = widget.appointment!.appointmentDate;
      _isEmergency = widget.appointment!.isEmergency;
      _reasonController.text = _reason;
      
      // Parse time if available
      // if (widget.appointment!.appointmentTime != null) {
      //   final timeParts = widget.appointment!.appointmentTime!.split(':');
      //   _selectedTime = TimeOfDay(
      //     hour: int.parse(timeParts[0]),
      //     minute: int.parse(timeParts[1]),
      //   );
      // }
    }
  }

  Future<void> _loadAvailableStaff() async {
    setState(() {
      _isLoadingStaff = true;
    });

    try {
      final staffType = _selectedType == 'nurse_consultation' ? 'nurse' : 'doctor';
      final staff = await ref.read(appointmentProvider.notifier).loadAvailableMedicalStaff(
        staffType: staffType,
        date: _selectedDate.toIso8601String().split('T')[0],
      );

      setState(() {
        _availableStaff = staff;
        _isLoadingStaff = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingStaff = false;
      });
      SmartDialog.showToast('Error loading available staff');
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
      SmartDialog.showToast('Error searching patients');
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

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPatient == null) {
      SmartDialog.showToast('Please select a patient');
      return;
    }
    if (_selectedStaffId == null) {
      SmartDialog.showToast('Please select a ${_selectedType == 'nurse_consultation' ? 'nurse' : 'doctor'}');
      return;
    }

    final appointmentData = {
      'patient_id': _selectedPatient!.id,
      'doctor_id': _selectedStaffId,
      'appointment_date': _selectedDate.toIso8601String().split('T')[0],
      'appointment_time': '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
      'type': _selectedType,
      'reason': _reason,
      'is_emergency': _isEmergency,
    };

    SmartDialog.showLoading(msg: 'Creating appointment...');

    try {
      final result = await ref
          .read(appointmentProvider.notifier)
          .createAppointment(appointmentData);

      SmartDialog.dismiss();

      if (result.isSuccess && mounted) {
        if (result.data!.isPendingPayment) {
          SmartDialog.showToast('Appointment created. Payment required to confirm.');
        } else {
          SmartDialog.showToast('Appointment confirmed successfully.');
        }
        Navigator.of(context).pop(true);
      } else {
        SmartDialog.showToast(result.error);
      }
    } catch (e) {
      SmartDialog.dismiss();
      SmartDialog.showToast('Error creating appointment');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNurseConsultation = _selectedType == 'nurse_consultation';
    final staffTypeName = isNurseConsultation ? 'nurse' : 'doctor';

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(isNurseConsultation),
                const SizedBox(height: 24),
                if (widget.patient == null) _buildPatientSearch(),
                if (widget.patient != null) _buildPatientCard(),
                const SizedBox(height: 20),
                _buildStaffSelection(isNurseConsultation, staffTypeName),
                const SizedBox(height: 20),
                _buildAppointmentType(),
                const SizedBox(height: 20),
                _buildDateTimeSelection(),
                const SizedBox(height: 20),
                _buildReasonField(),
                const SizedBox(height: 20),
                if (!isNurseConsultation) _buildEmergencyToggle(),
                const SizedBox(height: 30),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isNurseConsultation) {
    final title = isNurseConsultation 
        ? 'schedule_nurse_consultation'.tr()
        : widget.appointment == null
            ? 'book_appointment'.tr()
            : 'edit_appointment'.tr();

    final icon = isNurseConsultation ? Icons.local_hospital : Icons.calendar_today;

    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 12),
        Text(
          title,
          style: AppTextStyles.heading2.copyWith(color: AppColors.primary),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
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
            leading: const CircleAvatar(
              child: Icon(Icons.person),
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
      color: AppColors.grey100,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            const CircleAvatar(
              child: Icon(Icons.person),
            ),
            const SizedBox(width: 15),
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
                icon: const Icon(
                  Icons.close,
                  color: AppColors.error,
                ),
                onPressed: _removeSelectedPatient,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffSelection(bool isNurseConsultation, String staffTypeName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'select_$staffTypeName'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        
        if (_isLoadingStaff)
          const Center(child: CircularProgressIndicator())
        else if (_availableStaff.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: AppBorderRadius.borderRadiusMD,
            ),
            child: Text(
              'no_${staffTypeName}s_available'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.grey600),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableStaff.map((staff) {
              final isSelected = _selectedStaffId == staff.id;
              return _StaffCard(
                staff: staff,
                isSelected: isSelected,
                onTap: () => setState(() => _selectedStaffId = staff.id),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildAppointmentType() {
    final types = [
      if (_selectedType != 'nurse_consultation') ...[
        {'value': 'consultation', 'label': 'Consultation', 'icon': Icons.medical_services},
        {'value': 'checkup', 'label': 'Check Up', 'icon': Icons.health_and_safety},
        {'value': 'follow_up', 'label': 'Follow Up', 'icon': Icons.update},
        {'value': 'emergency', 'label': 'Emergency', 'icon': Icons.emergency},
      ],
      {'value': 'nurse_consultation', 'label': 'Nurse Consultation', 'icon': Icons.local_hospital},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'appointment_type'.tr(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: types.map((type) {
            final isSelected = _selectedType == type['value'];
            return FilterChip(
              label: Text(type['label']!.toString().tr()),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedType = type['value']!.toString();
                    _selectedStaffId = null;
                  });
                  _loadAvailableStaff();
                }
              },
              avatar: Icon(type['icon'] as IconData, size: 18),
              backgroundColor: Colors.white,
              selectedColor: AppColors.primary.withValues(alpha: .2),
              checkmarkColor: AppColors.primary,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDateTimeSelection() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'appointment_date'.tr(),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  hintText: 'select_date'.tr(),
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: AppBorderRadius.borderRadiusMD,
                  ),
                ),
                controller: TextEditingController(
                  text: '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                ),
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null && picked != _selectedDate) {
                    setState(() => _selectedDate = picked);
                    _loadAvailableStaff();
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'appointment_time'.tr(),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  hintText: 'select_time'.tr(),
                  prefixIcon: const Icon(Icons.access_time),
                  border: OutlineInputBorder(
                    borderRadius: AppBorderRadius.borderRadiusMD,
                  ),
                ),
                controller: TextEditingController(
                  text: _selectedTime.format(context),
                ),
                onTap: () async {
                  final TimeOfDay? picked = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (picked != null && picked != _selectedTime) {
                    setState(() => _selectedTime = picked);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReasonField() {
    return TextFormField(
      controller: _reasonController,
      decoration: InputDecoration(
        labelText: 'reason_optional'.tr(),
        border: OutlineInputBorder(
          borderRadius: AppBorderRadius.borderRadiusMD,
        ),
        alignLabelWithHint: true,
      ),
      maxLines: 3,
      onChanged: (value) => setState(() => _reason = value),
    );
  }

  Widget _buildEmergencyToggle() {
    return Row(
      children: [
        Switch(
          value: _isEmergency,
          onChanged: (value) => setState(() => _isEmergency = value),
          activeThumbColor: AppColors.error,
        ),
        const SizedBox(width: 8),
        Text(
          'emergency_appointment'.tr(),
          style: AppTextStyles.body.copyWith(
            color: _isEmergency ? AppColors.error : AppColors.grey600,
            fontWeight: _isEmergency ? FontWeight.w600 : FontWeight.normal,
          ),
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
          child: Text('cancel'.tr()),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: _submitForm,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
          ),
          child: Text(widget.appointment == null
              ? 'book_appointment'.tr()
              : 'update_appointment'.tr()),
        ),
      ],
    );
  }
}

class _StaffCard extends StatelessWidget {
  final MedicalStaff staff;
  final bool isSelected;
  final VoidCallback onTap;

  const _StaffCard({
    required this.staff,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: .1)
              : Colors.white,
          borderRadius: AppBorderRadius.borderRadiusMD,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.grey400,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withValues(alpha: .1),
                  child: Icon(
                    staff.isDoctor ? Icons.medical_services : Icons.local_hospital,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        staff.name,
                        style: AppTextStyles.body
                            .copyWith(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (staff.specialization != null && staff.specialization!.isNotEmpty)
                        Text(
                          staff.specialization!,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.grey600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (staff.consultationFee > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: .1),
                  borderRadius: AppBorderRadius.borderRadiusSM,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'fees'.tr(),
                      style: AppTextStyles.caption.copyWith(color: AppColors.info),
                    ),
                    const SizedBox(width: 4),
                    Text('${staff.consultationFee} SDG')
                  ],
                ),
              ),
            if (staff.hasAvailableSlots)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: .1),
                  borderRadius: AppBorderRadius.borderRadiusSM,
                ),
                child: Text(
                  '${staff.availableSlots} slots available',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.success,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}