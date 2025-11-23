import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';

class ReportsTab extends ConsumerWidget {
  final bool isMobile;

  const ReportsTab({
    super.key,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'billing_reports'.tr(),
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey800),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _ReportCard(
                title: 'daily_collection_report'.tr(),
                icon: Icons.today,
                onTap: () => _generateDailyReport(),
              ),
              _ReportCard(
                title: 'monthly_revenue_report'.tr(),
                icon: Icons.analytics,
                onTap: () => _generateMonthlyReport(),
              ),
              _ReportCard(
                title: 'insurance_claims_report'.tr(),
                icon: Icons.medical_services,
                onTap: () => _generateInsuranceReport(),
              ),
              _ReportCard(
                title: 'outstanding_payments'.tr(),
                icon: Icons.pending_actions,
                onTap: () => _generateOutstandingReport(),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'quick_statistics'.tr(),
                    style: AppTextStyles.heading4
                        .copyWith(color: AppColors.grey800),
                  ),
                  const SizedBox(height: 16),
                  _buildQuickStats(ref),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(WidgetRef ref) {
    return FutureBuilder(
      future: ref.read(billingStatsProvider.future),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
              child: CircularProgressIndicator(color: AppColors.primary));
        }

        if (snapshot.hasError) {
          return Center(child: Text('error_loading_stats'.tr()));
        }

        final stats = snapshot.data as BillingStats;

        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${stats.pending.count}',
                    style: AppTextStyles.heading2
                        .copyWith(color: AppColors.warning),
                  ),
                  Text('pending_bills'.tr(), textAlign: TextAlign.center),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${stats.paid.count}',
                    style: AppTextStyles.heading2
                        .copyWith(color: AppColors.success),
                  ),
                  Text('paid_bills'.tr(), textAlign: TextAlign.center),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${stats.overdue.count}',
                    style:
                        AppTextStyles.heading2.copyWith(color: AppColors.error),
                  ),
                  Text('overdue_bills'.tr(), textAlign: TextAlign.center),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _generateDailyReport() {
    SmartDialog.showToast('daily_report_generated'.tr());
  }

  void _generateMonthlyReport() {
    SmartDialog.showToast('monthly_report_generated'.tr());
  }

  void _generateInsuranceReport() {
    SmartDialog.showToast('insurance_report_generated'.tr());
  }

  void _generateOutstandingReport() {
    SmartDialog.showToast('outstanding_report_generated'.tr());
  }
} // Report Card

class _ReportCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ReportCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppBorderRadius.borderRadiusLG,
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'generate_report'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
