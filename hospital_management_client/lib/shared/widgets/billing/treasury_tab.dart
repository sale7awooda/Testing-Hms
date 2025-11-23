import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/providers/billing_provider.dart';

class TreasuryTab extends ConsumerWidget {
  final BillingState billingState;
  final bool isMobile;

  const TreasuryTab({
    super.key,
    required this.billingState,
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
            'treasury_overview'.tr(),
            style: AppTextStyles.heading3.copyWith(color: AppColors.grey800),
          ),
          const SizedBox(height: 16),
          _buildTreasuryStats(ref),
          const SizedBox(height: 24),
          _buildPaymentMethodsBreakdown(),
          const SizedBox(height: 24),
          _buildRecentTransactions(billingState),
        ],
      ),
    );
  }

  Widget _buildTreasuryStats(WidgetRef ref) {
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
              child: _TreasuryStatCard(
                title: 'total_collected'.tr(),
                amount: stats.totalRevenue,
                icon: Icons.attach_money,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'today_collected'.tr(),
                amount: stats.todayRevenue,
                icon: Icons.today,
                color: AppColors.info,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'pending_collection'.tr(),
                amount: stats.pending.amount,
                icon: Icons.pending,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _TreasuryStatCard(
                title: 'refunded'.tr(),
                amount: stats.refunded.amount,
                icon: Icons.currency_exchange,
                color: AppColors.error,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPaymentMethodsBreakdown() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'payment_methods_breakdown'.tr(),
              style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
            ),
            const SizedBox(height: 16),
            _PaymentMethodRow(
                method: 'cash'.tr(), amount: 15000, percentage: 40),
            _PaymentMethodRow(
                method: 'mobile_banking'.tr(), amount: 10000, percentage: 27),
            _PaymentMethodRow(
                method: 'insurance'.tr(), amount: 8000, percentage: 21),
            _PaymentMethodRow(
                method: 'card'.tr(), amount: 5000, percentage: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(BillingState billingState) {
    final recentBills = billingState.bills.take(5).toList();

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'recent_transactions'.tr(),
              style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
            ),
            const SizedBox(height: 16),
            ...recentBills.map((bill) => _TransactionRow(bill: bill)),
          ],
        ),
      ),
    );
  }
}



class _TreasuryStatCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _TreasuryStatCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Text(
                  '${amount.toStringAsFixed(0)} SDG',
                  style: AppTextStyles.heading3.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTextStyles.body.copyWith(
                color: AppColors.grey600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Transaction Row
class _TransactionRow extends StatelessWidget {
  final Bill bill;

  const _TransactionRow({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.patientName ?? '',
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  bill.billNumber,
                  style:
                      AppTextStyles.caption.copyWith(color: AppColors.grey600),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bill.statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bill.statusColor),
            ),
            child: Text(
              bill.statusDisplay,
              style: TextStyle(
                color: bill.statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${bill.paidAmount} SDG',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
// Payment Method Row
class _PaymentMethodRow extends StatelessWidget {
  final String method;
  final double amount;
  final double percentage;

  const _PaymentMethodRow({
    required this.method,
    required this.amount,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  method,
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '${amount.toStringAsFixed(0)} SDG',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 16),
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style:
                    AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: AppColors.grey200,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ],
      ),
    );
  }
}