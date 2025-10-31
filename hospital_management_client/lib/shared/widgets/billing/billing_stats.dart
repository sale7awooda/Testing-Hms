// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:hospital_management_client/core/models/billing_model.dart';

// import '../../../app/theme.dart';
// import '../../../core/providers/billing_provider.dart';

// class BillingStatsWidget extends ConsumerWidget {
//   const BillingStatsWidget({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final statsAsync = ref.watch(billingStatsProvider);

//     return statsAsync.when(
//       loading: () => _buildLoadingStats(),
//       error: (error, stack) => _buildErrorStats(ref),
//       data: (stats) => _buildStatsGrid(stats),
//     );
//   }

//   Widget _buildLoadingStats() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Card(
//         elevation: 4,
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceAround,
//             children: List.generate(4, (index) => const _StatShimmer()),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildErrorStats(WidgetRef ref) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Card(
//         elevation: 4,
//         color: AppColors.error.withValues(alpha:.1),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             children: [
//               Icon(Icons.error_outline, color: AppColors.error),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   'error_loading_stats'.tr(),
//                   style: AppTextStyles.body.copyWith(color: AppColors.error),
//                 ),
//               ),
//               FilledButton(
//                 onPressed: () => ref.invalidate(billingStatsProvider),
//                 style: FilledButton.styleFrom(
//                   backgroundColor: AppColors.error,
//                 ),
//                 child: Text('retry'.tr()),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildStatsGrid(BillingStats stats) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: GridView.count(
//         shrinkWrap: true,
//         physics: const NeverScrollableScrollPhysics(),
//         crossAxisCount: 4,
//         childAspectRatio: 1.65,
//         crossAxisSpacing: 12,
//         mainAxisSpacing: 12,
//         children: [
//           _StatCard(
//             title: 'total_revenue'.tr(),
//             value: '${stats.totalRevenue.toStringAsFixed(2)} SDG',
//             icon: Icons.attach_money_outlined,
//             color: AppColors.success,
//             gradient: const LinearGradient(
//               colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
//             ),
//           ),
//           _StatCard(
//             title: 'today_revenue'.tr(),
//             value: '${stats.todayRevenue.toStringAsFixed(2)} SDG',
//             icon: Icons.today,
//             color: AppColors.info,
//             gradient: const LinearGradient(
//               colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
//             ),
//           ),
//           _StatCard(
//             title: 'pending'.tr(),
//             value: '${stats.pending.count} bills',
//             subtitle: '${stats.pending.amount.toStringAsFixed(2)} SDG',
//             icon: Icons.pending_outlined,
//             color: AppColors.warning,
//             gradient: const LinearGradient(
//               colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
//             ),
//           ),
//           _StatCard(
//             title: 'outstanding'.tr(),
//             value: '${stats.partial.count} bills',
//             subtitle: '${stats.partial.amount.toStringAsFixed(2)} SDG',
//             icon: Icons.schedule,
//             color: AppColors.error,
//             gradient: const LinearGradient(
//               colors: [Color.fromARGB(255, 221, 45, 13), Color.fromARGB(255, 197, 69, 46)],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _StatCard extends StatelessWidget {
//   final String title;
//   final String value;
//   final String? subtitle;
//   final IconData icon;
//   final Color color;
//   final Gradient gradient;

//   const _StatCard({
//     required this.title,
//     required this.value,
//     this.subtitle,
//     required this.icon,
//     required this.color,
//     required this.gradient,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       elevation: 4,
//       shape: RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusLG),
//       child: Container(
//         decoration: BoxDecoration(
//           gradient: gradient,
//           borderRadius: AppBorderRadius.borderRadiusLG,
//         ),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               // Title and Icon
//               Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.white.withValues(alpha:.2),
//                       shape: BoxShape.circle,
//                     ),
//                     child: Icon(icon, size: 18, color: Colors.white),
//                   ),
//                   const SizedBox(width: 8),
//                   Text(
//                     title,
//                     style: AppTextStyles.bodySmall.copyWith(
//                       color: Colors.white.withValues(alpha:.9),
//                       fontWeight: FontWeight.w500,
//                     ),
//                     maxLines: 2,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
              
//               // Value
//               Text(
//                 value,
//                 style: AppTextStyles.heading3.copyWith(
//                   color: Colors.white,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
              
//               // Subtitle
//               if (subtitle != null) ...[
//                 const SizedBox(height: 4),
//                 Text(
//                   subtitle!,
//                   style: AppTextStyles.caption.copyWith(
//                     color: Colors.white.withValues(alpha:.8),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _StatShimmer extends StatelessWidget {
//   const _StatShimmer();

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       elevation: 4,
//       child: Container(
//         width: 190,
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: AppColors.grey200,
//           borderRadius: AppBorderRadius.borderRadiusLG,
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Shimmer title row
//             Row(
//               children: [
//                 Container(
//                   width: 24,
//                   height: 24,
//                   decoration: BoxDecoration(
//                     color: AppColors.grey400,
//                     shape: BoxShape.circle,
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Container(
//                     height: 16,
//                     decoration: BoxDecoration(
//                       color: AppColors.grey400,
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//             // Shimmer value
//             Container(
//               width: double.infinity,
//               height: 24,
//               decoration: BoxDecoration(
//                 color: AppColors.grey400,
//                 borderRadius: BorderRadius.circular(4),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }