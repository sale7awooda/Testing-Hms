// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:hospital_management_client/core/models/billing_model.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/providers/billing_provider.dart';

// class TreasuryTab extends ConsumerWidget {
//   const TreasuryTab({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final statsAsync = ref.watch(billingStatsProvider);

//     return statsAsync.when(
//       loading: () => const Center(child: CircularProgressIndicator()),
//       error: (error, stack) => Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.error_outline,
//               size: 64,
//               color: AppColors.error,
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'error_loading_stats'.tr(),
//               style: AppTextStyles.body.copyWith(color: AppColors.error),
//             ),
//             const SizedBox(height: 8),
//             FilledButton(
//               onPressed: () => ref.invalidate(billingStatsProvider),
//               child: Text('retry'.tr()),
//             ),
//           ],
//         ),
//       ),
//       data: (stats) {
//         return Container(
//           width: double.infinity,
//           padding: const EdgeInsets.all(16),
//           child: ListView(
//             children: [
//               // Quick Stats
//               _buildQuickStats(stats),
//               const SizedBox(height: 24),
              
//               // Charts
//               Row(
//                 children: [
//                   // Payment Status Chart
//                   Expanded(
//                     child: _buildPaymentStatusChart(stats),
//                   ),
//                   const SizedBox(width: 16),
                  
//                   // Revenue Chart
//                   Expanded(
//                     child: _buildRevenueChart(stats),
//                   ),
//                 ],
//               ),
              
//               const SizedBox(height: 24),
              
//               // Recent Activity
//               _buildRecentActivity(),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildQuickStats(BillingStats stats) {
//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'financial_overview'.tr(),
//               style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
//             ),
//             const SizedBox(height: 16),
//             Wrap(
//               spacing: 16,
//               runSpacing: 16,
//               children: [
//                 _StatItem(
//                   label: 'total_revenue'.tr(),
//                   value: '${stats.totalRevenue.toStringAsFixed(2)} SDG',
//                   icon: Icons.attach_money,
//                   color: AppColors.success,
//                 ),
//                 _StatItem(
//                   label: 'today_revenue'.tr(),
//                   value: '${stats.todayRevenue.toStringAsFixed(2)} SDG',
//                   icon: Icons.today,
//                   color: AppColors.info,
//                 ),
//                 _StatItem(
//                   label: 'pending_payments'.tr(),
//                   value: '${stats.pending.amount.toStringAsFixed(2)} SDG',
//                   icon: Icons.pending,
//                   color: AppColors.warning,
//                 ),
//                 _StatItem(
//                   label: 'outstanding'.tr(),
//                   value: '${stats.partial.amount.toStringAsFixed(2)} SDG',
//                   icon: Icons.schedule,
//                   color: AppColors.error,
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildPaymentStatusChart(BillingStats stats) {
//     final chartData = [
//       _ChartData('Paid', stats.paid.amount, AppColors.success),
//       _ChartData('Pending', stats.pending.amount, AppColors.warning),
//       _ChartData('Partial', stats.partial.amount, AppColors.info),
//       _ChartData('Overdue', stats.overdue.amount, AppColors.error),
//       _ChartData('Refunded', stats.refunded.amount, AppColors.primary),
//     ];

//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'payment_status_distribution'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 16),
//             // Expanded(
//             //   child: SfCircularChart(
//             //     series: <CircularSeries>[
//             //       DoughnutSeries<_ChartData, String>(
//             //         dataSource: chartData,
//             //         xValueMapper: (_ChartData data, _) => data.x,
//             //         yValueMapper: (_ChartData data, _) => data.y,
//             //         pointColorMapper: (_ChartData data, _) => data.color,
//             //         dataLabelMapper: (_ChartData data, _) => '${data.x}\n${data.y.toStringAsFixed(0)}',
//             //         dataLabelSettings: const DataLabelSettings(
//             //           isVisible: true,
//             //           labelPosition: ChartDataLabelPosition.outside,
//             //         ),
//             //       )
//             //     ],
//             //   ),
//             // ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildRevenueChart(BillingStats stats) {
//     // Mock data for monthly revenue - in real app, you'd fetch this from API
//     final monthlyData = [
//       _ChartData('Jan', 45000, AppColors.primary),
//       _ChartData('Feb', 52000, AppColors.primary),
//       _ChartData('Mar', 48000, AppColors.primary),
//       _ChartData('Apr', 61000, AppColors.primary),
//       _ChartData('May', 55000, AppColors.primary),
//       _ChartData('Jun', 68000, AppColors.primary),
//     ];

//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'monthly_revenue_trend'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 16),
//             // Expanded(
//             //   child: SfCartesianChart(
//             //     primaryXAxis: CategoryAxis(),
//             //     series: <ChartSeries>[
//             //       ColumnSeries<_ChartData, String>(
//             //         dataSource: monthlyData,
//             //         xValueMapper: (_ChartData data, _) => data.x,
//             //         yValueMapper: (_ChartData data, _) => data.y,
//             //         color: AppColors.primary,
//             //         dataLabelSettings: const DataLabelSettings(isVisible: true),
//             //       )
//             //     ],
//             //   ),
//             // ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildRecentActivity() {
//     // Mock recent activity - in real app, fetch from API
//     final activities = [
//       _ActivityItem('Payment Received', 'BILL-001', 150.00, DateTime.now().subtract(const Duration(hours: 1))),
//       _ActivityItem('Insurance Claim Submitted', 'BILL-002', 200.00, DateTime.now().subtract(const Duration(hours: 3))),
//       _ActivityItem('Refund Processed', 'BILL-003', 75.00, DateTime.now().subtract(const Duration(days: 1))),
//       _ActivityItem('Payment Received', 'BILL-004', 300.00, DateTime.now().subtract(const Duration(days: 1))),
//     ];

//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'recent_activity'.tr(),
//               style: AppTextStyles.heading4.copyWith(color: AppColors.grey800),
//             ),
//             const SizedBox(height: 16),
//             ...activities.map((activity) => _ActivityRow(activity: activity)),
//           ],
//         ),
//       ),
//     );
//   }
// }

// class _StatItem extends StatelessWidget {
//   final String label;
//   final String value;
//   final IconData icon;
//   final Color color;

//   const _StatItem({
//     required this.label,
//     required this.value,
//     required this.icon,
//     required this.color,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: 180,
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: color.withValues(alpha: .1),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withValues(alpha:.3)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: color.withValues(alpha:.2),
//                   shape: BoxShape.circle,
//                 ),
//                 child: Icon(icon, size: 20, color: color),
//               ),
//               const Spacer(),
//               Text(
//                 value,
//                 style: AppTextStyles.heading3.copyWith(
//                   color: color,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Text(
//             label,
//             style: AppTextStyles.bodySmall.copyWith(
//               color: AppColors.grey600,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _ChartData {
//   final String x;
//   final double y;
//   final Color color;

//   _ChartData(this.x, this.y, this.color);
// }

// class _ActivityItem {
//   final String type;
//   final String billNumber;
//   final double amount;
//   final DateTime timestamp;

//   _ActivityItem(this.type, this.billNumber, this.amount, this.timestamp);
// }

// class _ActivityRow extends StatelessWidget {
//   final _ActivityItem activity;

//   const _ActivityRow({required this.activity});

//   Color _getActivityColor(String type) {
//     switch (type) {
//       case 'Payment Received': return AppColors.success;
//       case 'Insurance Claim Submitted': return AppColors.info;
//       case 'Refund Processed': return AppColors.warning;
//       default: return AppColors.grey600;
//     }
//   }

//   IconData _getActivityIcon(String type) {
//     switch (type) {
//       case 'Payment Received': return Icons.payment;
//       case 'Insurance Claim Submitted': return Icons.medical_services;
//       case 'Refund Processed': return Icons.refresh;
//       default: return Icons.receipt;
//     }
//   }

//   String _formatTimeAgo(DateTime timestamp) {
//     final now = DateTime.now();
//     final difference = now.difference(timestamp);

//     if (difference.inMinutes < 1) return 'just_now'.tr();
//     if (difference.inMinutes < 60) return 'minutes_ago'.tr(args: [difference.inMinutes.toString()]);
//     if (difference.inHours < 24) return 'hours_ago'.tr(args: [difference.inHours.toString()]);
//     return 'days_ago'.tr(args: [difference.inDays.toString()]);
//   }

//   @override
//   Widget build(BuildContext context) {
//     final color = _getActivityColor(activity.type);
//     final icon = _getActivityIcon(activity.type);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: AppColors.grey50,
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: color.withValues(alpha:.1),
//               shape: BoxShape.circle,
//             ),
//             child: Icon(icon, size: 16, color: color),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   activity.type,
//                   style: AppTextStyles.bodySmall.copyWith(
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.grey800,
//                   ),
//                 ),
//                 Text(
//                   activity.billNumber,
//                   style: AppTextStyles.caption.copyWith(
//                     color: AppColors.grey600,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               Text(
//                 '${activity.amount.toStringAsFixed(2)} SDG',
//                 style: AppTextStyles.bodySmall.copyWith(
//                   fontWeight: FontWeight.w700,
//                   color: color,
//                 ),
//               ),
//               Text(
//                 _formatTimeAgo(activity.timestamp),
//                 style: AppTextStyles.caption.copyWith(
//                   color: AppColors.grey600,
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }