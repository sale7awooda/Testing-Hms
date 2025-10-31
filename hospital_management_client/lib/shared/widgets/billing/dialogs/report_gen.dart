import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/app/theme.dart';

class ReportGenerationDialog extends ConsumerStatefulWidget {
  final String reportType;

  const ReportGenerationDialog({super.key, required this.reportType});

  @override
  ConsumerState<ReportGenerationDialog> createState() => _ReportGenerationDialogState();
}

class _ReportGenerationDialogState extends ConsumerState<ReportGenerationDialog> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String _selectedFormat = 'pdf';
  bool _includeDetails = true;
  bool _isGenerating = false;

  Future<void> _generateReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      // Simulate report generation
      await Future.delayed(const Duration(seconds: 2));
      
      SmartDialog.showToast('${widget.reportType} ${'report_generated'.tr()}');
      SmartDialog.dismiss();
    } catch (e) {
      SmartDialog.showToast('error_generating_report'.tr());
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  String get _reportTitle {
    switch (widget.reportType) {
      case 'daily_collection':
        return 'daily_collection_report'.tr();
      case 'monthly_revenue':
        return 'monthly_revenue_report'.tr();
      case 'insurance_claims':
        return 'insurance_claims_report'.tr();
      case 'outstanding_payments':
        return 'outstanding_payments_report'.tr();
      default:
        return 'report'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppBorderRadius.borderRadiusLG,
                  ),
                  child: Icon(Icons.analytics, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _reportTitle,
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
                  onPressed: () => SmartDialog.dismiss(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Date Range Selection
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'select_date_range'.tr(),
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('start_date'.tr(), style: AppTextStyles.bodySmall),
                              const SizedBox(height: 4),
                              TextFormField(
                                decoration: InputDecoration(
                                  hintText: 'select_start_date'.tr(),
                                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                                ),
                                controller: TextEditingController(
                                  text: '${_startDate.day}/${_startDate.month}/${_startDate.year}'
                                ),
                                onTap: () => _selectStartDate(),
                                readOnly: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('end_date'.tr(), style: AppTextStyles.bodySmall),
                              const SizedBox(height: 4),
                              TextFormField(
                                decoration: InputDecoration(
                                  hintText: 'select_end_date'.tr(),
                                  border: OutlineInputBorder(borderRadius: AppBorderRadius.borderRadiusMD),
                                ),
                                controller: TextEditingController(
                                  text: '${_endDate.day}/${_endDate.month}/${_endDate.year}'
                                ),
                                onTap: () => _selectEndDate(),
                                readOnly: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Report Options
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'report_options'.tr(),
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    
                    // Format Selection
                    Row(
                      children: [
                        Text('format'.tr(), style: AppTextStyles.body),
                        const Spacer(),
                        Wrap(
                          spacing: 12,
                          children: [
                            _FormatOption(
                              format: 'pdf',
                              label: 'PDF',
                              icon: Icons.picture_as_pdf,
                              isSelected: _selectedFormat == 'pdf',
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() => _selectedFormat = 'pdf');
                                }
                              },
                            ),
                            _FormatOption(
                              format: 'excel',
                              label: 'Excel',
                              icon: Icons.table_chart,
                              isSelected: _selectedFormat == 'excel',
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() => _selectedFormat = 'excel');
                                }
                              },
                            ),
                            _FormatOption(
                              format: 'csv',
                              label: 'CSV',
                              icon: Icons.grid_on,
                              isSelected: _selectedFormat == 'csv',
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() => _selectedFormat = 'csv');
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Additional Options
                    SwitchListTile(
                      title: Text('include_detailed_breakdown'.tr()),
                      value: _includeDetails,
                      onChanged: (value) {
                        setState(() => _includeDetails = value);
                      },
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Preview Section
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'report_preview'.tr(),
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.grey50,
                        borderRadius: AppBorderRadius.borderRadiusMD,
                      ),
                      child: Column(
                        children: [
                          _PreviewRow(label: 'report_type'.tr(), value: _reportTitle),
                          _PreviewRow(label: 'date_range'.tr(), value: '${_startDate.day}/${_startDate.month}/${_startDate.year} - ${_endDate.day}/${_endDate.month}/${_endDate.year}'),
                          _PreviewRow(label: 'format'.tr(), value: _selectedFormat.toUpperCase()),
                          _PreviewRow(label: 'include_details'.tr(), value: _includeDetails ? 'yes'.tr() : 'no'.tr()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _isGenerating ? null : () => SmartDialog.dismiss(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: Text('cancel'.tr()),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _isGenerating ? null : _generateReport,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: _isGenerating
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.download, size: 18),
                            const SizedBox(width: 8),
                            Text('generate_report'.tr()),
                          ],
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }
}

class _FormatOption extends StatelessWidget {
  final String format;
  final String label;
  final IconData icon;
  final bool isSelected;
  final Function(bool) onSelected;

  const _FormatOption({
    required this.format,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: onSelected,
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary.withValues(alpha: 0.1),
      checkmarkColor: AppColors.primary,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.grey400,
          width: isSelected ? 2 : 1,
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreviewRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(value),
        ],
      ),
    );
  }
}