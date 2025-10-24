import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';

import '../../../../app/theme.dart';

class PatientFormDialog extends ConsumerStatefulWidget {
  final Patient? patient;

  const PatientFormDialog({super.key, this.patient});

  @override
  ConsumerState<PatientFormDialog> createState() => _PatientFormDialogState();
}

class _PatientFormDialogState extends ConsumerState<PatientFormDialog>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _ageController = TextEditingController();
  final _symptomsController = TextEditingController();
  final _medicalHistoryController = TextEditingController();
  final _insuranceDetailsController = TextEditingController();
  final _emergencyContactsController = TextEditingController();

  String _selectedGender = 'male';
  String _selectedType = 'outpatient';
  String? _selectedBloodType;
  bool _isSubmitting = false;
  // late AnimationController _animationController;
  // late Animation<double> _scaleAnimation;

  final List<String> _bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-'
  ];
  final List<String> _patientTypes = ['inpatient', 'outpatient', 'emergency'];
  final List<String> _genders = ['male', 'female'];

  @override
  void initState() {
    super.initState();
    // _animationController = AnimationController(
    //   duration: const Duration(milliseconds: 300),
    //   vsync: this,
    // );
    // _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
    //   CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    // );

    if (widget.patient != null) {
      _populateForm();
    }

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _animationController.forward();
    // });
  }

  void _populateForm() {
    final patient = widget.patient!;
    _fullNameController.text = patient.fullName;
    _phoneController.text = patient.phone;
    _addressController.text = patient.address;
    _ageController.text = patient.age.toString();
    _symptomsController.text = patient.symptoms ?? '';
    _medicalHistoryController.text = patient.medicalHistory ?? '';
    _insuranceDetailsController.text = patient.insuranceDetails ?? '';
    _emergencyContactsController.text = patient.emergencyContacts ?? '';
    _selectedGender = patient.gender;
    _selectedType = patient.type;
    _selectedBloodType = patient.bloodType;
  }

  @override
  void dispose() {
    // _animationController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _symptomsController.dispose();
    _medicalHistoryController.dispose();
    _insuranceDetailsController.dispose();
    _emergencyContactsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.patient != null;
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(10),
        child: Container(
          width: 650,
          constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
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
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Enhanced Header with gradient
                Container(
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
                          isEditing
                              ? Icons.edit_rounded
                              : Icons.person_add_rounded,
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
                              isEditing
                                  ? 'edit_patient'.tr()
                                  : 'create_patient'.tr(),
                              style: AppTextStyles.heading3.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isEditing
                                  ? 'update_patient_details'.tr()
                                  : 'add_new_patient_to_system'.tr(),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_isSubmitting)
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: AppColors.white,
                            size: 24,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                    ],
                  ),
                ),

                // Form Content
                Expanded(
                  child: _isSubmitting
                      ? _buildLoadingState()
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Personal Information Section
                              _buildSectionHeader(
                                'personal_info'.tr(),
                                Icons.person_outlined,
                              ),
                              const SizedBox(height: 10),

                              // Full Name
                              _buildTextField(
                                controller: _fullNameController,
                                label: 'full_name'.tr(),
                                icon: Icons.badge_outlined,
                                isRequired: true,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'required_field'.tr();
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),

                              // Age, Gender, Blood Type, Patient Type in 2x2 grid
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 2,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 4.0,
                                children: [
                                  // Age
                                  _buildTextField(
                                    controller: _ageController,
                                    label: 'age'.tr(),
                                    icon: Icons.cake_outlined,
                                    keyboardType: TextInputType.number,
                                    isRequired: true,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'required_field'.tr();
                                      }
                                      final age = int.tryParse(value);
                                      if (age == null || age < 0 || age > 150) {
                                        return 'invalid_age'.tr();
                                      }
                                      return null;
                                    },
                                  ),
                                  // Gender
                                  _buildDropdown(
                                    value: _selectedGender,
                                    label: 'gender'.tr(),
                                    icon: Icons.female_outlined,
                                    items: _genders,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedGender = value!;
                                      });
                                    },
                                    isRequired: true,
                                  ),
                                  // Blood Type
                                  _buildDropdown(
                                    value: _selectedBloodType,
                                    label: 'blood_type'.tr(),
                                    icon: Icons.bloodtype_outlined,
                                    items: _bloodTypes,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedBloodType = value;
                                      });
                                    },
                                  ),
                                  // Patient Type
                                  _buildDropdown(
                                    value: _selectedType,
                                    label: 'type'.tr(),
                                    icon: Icons.local_hospital_outlined,
                                    items: _patientTypes,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedType = value!;
                                      });
                                    },
                                    isRequired: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),

                              // Contact Information Section
                              _buildSectionHeader(
                                'contact_info'.tr(),
                                Icons.contact_phone_outlined,
                              ),
                              const SizedBox(height: 10),

                              // Phone
                              _buildTextField(
                                controller: _phoneController,
                                label: 'phone'.tr(),
                                icon: Icons.phone_iphone_outlined,
                                keyboardType: TextInputType.phone,
                                isRequired: true,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'required_field'.tr();
                                  }
                                  if (!RegExp(r'^[0-9+\-\s()]{10,}$')
                                      .hasMatch(value)) {
                                    return 'invalid_phone'.tr();
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),

                              // Address
                              _buildTextField(
                                controller: _addressController,
                                label: 'address'.tr(),
                                icon: Icons.location_on_outlined,
                                maxLines: 2,
                                isRequired: true,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'required_field'.tr();
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),

                              // Emergency Contacts
                              _buildTextField(
                                controller: _emergencyContactsController,
                                label: 'emergency_contacts'.tr(),
                                icon: Icons.emergency_outlined,
                                maxLines: 2,
                                helperText: 'emergency_contacts_helper'.tr(),
                              ),
                              const SizedBox(height: 15),

                              // Medical Information Section
                              _buildSectionHeader(
                                'medical_info'.tr(),
                                Icons.medical_services_outlined,
                              ),
                              const SizedBox(height: 10),

                              // Symptoms
                              _buildTextField(
                                controller: _symptomsController,
                                label: 'symptoms'.tr(),
                                icon: Icons.sick_outlined,
                                maxLines: 3,
                                helperText: 'symptoms_helper'.tr(),
                              ),
                              const SizedBox(height: 10),

                              // Medical History
                              _buildTextField(
                                controller: _medicalHistoryController,
                                label: 'medical_history'.tr(),
                                icon: Icons.history_outlined,
                                maxLines: 3,
                                helperText: 'medical_history_helper'.tr(),
                              ),
                              const SizedBox(height: 10),

                              // Insurance Details
                              _buildTextField(
                                controller: _insuranceDetailsController,
                                label: 'insurance_details'.tr(),
                                icon: Icons.credit_card_outlined,
                                maxLines: 2,
                                helperText: 'insurance_details_helper'.tr(),
                              ),
                            ],
                          ),
                        ),
                ),

                // Enhanced Actions with better visual feedback
                Container(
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
                      if (!_isSubmitting)
                        _buildActionButton(
                          text: 'cancel'.tr(),
                          icon: Icons.close_rounded,
                          type: ActionButtonType.secondary,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      const SizedBox(width: 15),
                      _buildActionButton(
                        text: isEditing ? 'update'.tr() : 'create'.tr(),
                        icon:
                            isEditing ? Icons.check_rounded : Icons.add_rounded,
                        type: ActionButtonType.primary,
                        isLoading: _isSubmitting,
                        onPressed: _submitForm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ));
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LoadingAnimationWidget.threeRotatingDots(
            color: AppColors.primary,
            size: 50,
          ),
          const SizedBox(height: 20),
          Text(
            widget.patient != null
                ? 'updating_patient'.tr()
                : 'creating_patient'.tr(),
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'please_wait'.tr(),
            style: AppTextStyles.body.copyWith(
              color: AppColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: .05),
        borderRadius: AppBorderRadius.borderRadiusLG,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 25,
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isRequired = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? helperText,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (helperText != null) ...[
          Text(
            helperText,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 4),
        ],
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            labelText: '$label${isRequired ? ' *' : ''}',
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.grey400),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.grey400),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.error),
            ),
            filled: true,
            fillColor: AppColors.grey50,
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required Function(String?) onChanged,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(
            labelText: '$label${isRequired ? ' *' : ''}',
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.grey400),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.grey400),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppBorderRadius.borderRadiusMD,
              borderSide: BorderSide(color: AppColors.primary, width: 2),
            ),
            filled: true,
            fillColor: AppColors.grey50,
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(
                item.tr(),
                style: AppTextStyles.body,
              ),
            );
          }).toList(),
          onChanged: onChanged,
          validator: isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'required_field'.tr();
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String text,
    required IconData icon,
    required ActionButtonType type,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    final isPrimary = type == ActionButtonType.primary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? AppColors.primary : AppColors.grey200,
          foregroundColor: isPrimary ? AppColors.white : AppColors.grey800,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: LoadingAnimationWidget.threeRotatingDots(
                  color: isPrimary ? AppColors.white : AppColors.primary,
                  size: 20,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    text,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });

      try {
        final patient = Patient(
          id: widget.patient?.id ?? 0,
          patientId: widget.patient?.patientId ?? '',
          fullName: _fullNameController.text.trim(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          age: int.parse(_ageController.text),
          gender: _selectedGender,
          bloodType: _selectedBloodType,
          type: _selectedType,
          symptoms: _symptomsController.text.trim().isEmpty
              ? null
              : _symptomsController.text.trim(),
          medicalHistory: _medicalHistoryController.text.trim().isEmpty
              ? null
              : _medicalHistoryController.text.trim(),
          insuranceDetails: _insuranceDetailsController.text.trim().isEmpty
              ? null
              : _insuranceDetailsController.text.trim(),
          emergencyContacts: _emergencyContactsController.text.trim().isEmpty
              ? null
              : _emergencyContactsController.text.trim(),
          createdAt: widget.patient?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final patientProv = ref.read(patientProvider.notifier);
        final ApiResult<Patient> result = widget.patient != null
            ? await patientProv.updatePatient(patient.id, patient)
            : await patientProv.createPatient(patient);

        if (result.isSuccess && mounted) {
          // Add success animation before closing
          // await _animationController.reverse();
          Navigator.of(context).pop();
        } else if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
          // Show error with better UX
          _showErrorSnackbar(result.error);
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
          _showErrorSnackbar('unexpected_error_try_again'.tr());
        }
        debugPrint('❌ Form submission error: $e');
      }
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: AppColors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: AppBorderRadius.borderRadiusMD,
        ),
      ),
    );
  }
}

enum ActionButtonType {
  primary,
  secondary,
}
