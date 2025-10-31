// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
// import 'package:hospital_management_client/shared/widgets/billing/dialogs/insurance_claim_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class InsuranceClaimsTab extends ConsumerStatefulWidget {
//   const InsuranceClaimsTab({super.key});

//   @override
//   ConsumerState<InsuranceClaimsTab> createState() => _InsuranceClaimsTabState();
// }

// class _InsuranceClaimsTabState extends ConsumerState<InsuranceClaimsTab> {
//   @override
//   void initState() {
//     super.initState();
//     _loadInitialData();
//   }

//   void _loadInitialData() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(billingProvider.notifier).loadInsuranceClaims();
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final state = ref.watch(billingProvider);
//     final notifier = ref.read(billingProvider.notifier);

//     return Column(
//       children: [
//         // Filters
//         _buildFilters(state, notifier),
        
//         // Claims List
//         Expanded(
//           child: RefreshIndicator(
//             onRefresh: () async {
//               await notifier.loadInsuranceClaims();
//             },
//             child: _buildClaimsList(state, notifier),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildFilters(BillingState state, BillingProvider notifier) {
//     return Card(
//       margin: const EdgeInsets.all(16),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'filter_claims'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 12),
//             Wrap(
//               spacing: 12,
//               runSpacing: 12,
//               children: [
//                 // Status Filter
//                 _buildStatusFilter(state, notifier),
                
//                 // Clear Filters
//                 if (state.insuranceFilters.hasActiveFilters)
//                   ActionChip(
//                     label: Text('clear_filters'.tr()),
//                     onPressed: () => notifier.resetInsuranceFilters(),
//                     backgroundColor: AppColors.error.withValues(alpha: .1),
//                     labelStyle: AppTextStyles.bodySmall.copyWith(
//                       color: AppColors.error,
//                     ),
//                   ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildStatusFilter(BillingState state, BillingProvider notifier) {
//     final statuses = [
//       {'value': '', 'label': 'all_statuses'},
//       {'value': 'pending', 'label': 'pending'},
//       {'value': 'submitted', 'label': 'submitted'},
//       {'value': 'approved', 'label': 'approved'},
//       {'value': 'rejected', 'label': 'rejected'},
//       {'value': 'paid', 'label': 'paid'},
//     ];

//     return DropdownMenu<String>(
//       initialSelection: state.insuranceFilters.status,
//       label: Text('status'.tr()),
//       onSelected: (value) {
//         notifier.loadInsuranceClaims(status: value ?? '');
//       },
//       dropdownMenuEntries: statuses.map((status) {
//         return DropdownMenuEntry<String>(
//           value: status['value']??'empty',
//           label: status['label']!.tr(),
//         );
//       }).toList(),
//     );
//   }

//   Widget _buildClaimsList(BillingState state, BillingProvider notifier) {
//     if (state.isLoadingInsurance && state.insuranceClaims.isEmpty) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     if (state.insuranceClaims.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.medical_services_outlined,
//               size: 64,
//               color: AppColors.grey400,
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'no_insurance_claims'.tr(),
//               style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'insurance_claims_will_appear_here'.tr(),
//               style: AppTextStyles.body.copyWith(color: AppColors.grey400),
//             ),
//           ],
//         ),
//       );
//     }

//     return ListView.builder(
//       itemCount: state.insuranceClaims.length,
//       itemBuilder: (context, index) {
//         final claim = state.insuranceClaims[index];
//         return _InsuranceClaimCard(claim: claim);
//       },
//     );
//   }
// }

// class _InsuranceClaimCard extends ConsumerWidget {
//   final Bill claim;

//   const _InsuranceClaimCard({
//     required this.claim,
//   });

//   Color _getClaimStatusColor(String status) {
//     switch (status) {
//       case 'pending': return Colors.orange;
//       case 'submitted': return Colors.blue;
//       case 'approved': return Colors.green;
//       case 'rejected': return Colors.red;
//       case 'paid': return Colors.purple;
//       default: return Colors.grey;
//     }
//   }

//   String _getClaimStatusDisplay(String status) {
//     switch (status) {
//       case 'pending': return 'pending'.tr();
//       case 'submitted': return 'submitted'.tr();
//       case 'approved': return 'approved'.tr();
//       case 'rejected': return 'rejected'.tr();
//       case 'paid': return 'paid'.tr();
//       default: return status;
//     }
//   }

//   IconData _getClaimStatusIcon(String status) {
//     switch (status) {
//       case 'pending': return Icons.pending;
//       case 'submitted': return Icons.send;
//       case 'approved': return Icons.check_circle;
//       case 'rejected': return Icons.cancel;
//       case 'paid': return Icons.attach_money;
//       default: return Icons.help;
//     }
//   }

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final notifier = ref.read(billingProvider.notifier);
//     final statusColor = _getClaimStatusColor(claim.insuranceClaimStatus ?? 'pending');
//     final statusIcon = _getClaimStatusIcon(claim.insuranceClaimStatus ?? 'pending');

//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Header
//             Row(
//               children: [
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         claim.billNumber,
//                         style: AppTextStyles.body.copyWith(
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         claim.patientName ?? 'Unknown Patient',
//                         style: AppTextStyles.body.copyWith(
//                           color: AppColors.grey800,
//                         ),
//                       ),
//                       if (claim.insuranceClaimStatus != null)
//                         Text(
//                           claim.insuranceClaimStatus!,
//                           style: AppTextStyles.caption.copyWith(
//                             color: AppColors.grey600,
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                   decoration: BoxDecoration(
//                     color: statusColor.withValues(alpha:.1),
//                     borderRadius: BorderRadius.circular(20),
//                     border: Border.all(color: statusColor),
//                   ),
//                   child: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Icon(statusIcon, size: 16, color: statusColor),
//                       const SizedBox(width: 4),
//                       Text(
//                         _getClaimStatusDisplay(claim.insuranceClaimStatus ?? 'pending'),
//                         style: AppTextStyles.bodySmall.copyWith(
//                           color: statusColor,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),

//             const SizedBox(height: 12),

//             // Claim Details
//             Row(
//               children: [
//                 _ClaimDetailItem(
//                   icon: Icons.attach_money,
//                   text: 'claim_amount'.tr(),
//                   value: '${claim.finalAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 const SizedBox(width: 16),
//                 _ClaimDetailItem(
//                   icon: Icons.payment,
//                   text: 'insurance_paid'.tr(),
//                   value: '${claim.insurancePaidAmount.toStringAsFixed(2)} SDG',
//                 ),
//                 const SizedBox(width: 16),
//                 _ClaimDetailItem(
//                   icon: Icons.calendar_today,
//                   text: 'submission_date'.tr(),
//                   value: '${claim.billDate.day}/${claim.billDate.month}/${claim.billDate.year}',
//                 ),
//               ],
//             ),

//             const SizedBox(height: 12),

//             // Notes
//             if (claim.insuranceNotes != null && claim.insuranceNotes!.isNotEmpty)
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'notes'.tr(),
//                     style: AppTextStyles.caption.copyWith(
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.grey600,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     claim.insuranceNotes!,
//                     style: AppTextStyles.bodySmall.copyWith(
//                       color: AppColors.grey800,
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                 ],
//               ),

//             // Actions
//             Row(
//               children: [
//                 FilledButton.icon(
//                   onPressed: () => _updateClaimStatus(claim, notifier),
//                   icon: const Icon(Icons.update, size: 16),
//                   label: Text('update_status'.tr()),
//                 ),
//                 const Spacer(),
//                 IconButton(
//                   onPressed: () => _viewClaimDetails(claim),
//                   icon: const Icon(Icons.visibility_outlined),
//                   tooltip: 'view_details'.tr(),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   void _updateClaimStatus(Bill claim, BillingProvider notifier) {
//     SmartDialog.show(
//       builder: (context) => InsuranceClaimDialog(
//         claim: claim,
//         onUpdateSuccess: () {
//           SmartDialog.showToast('claim_status_updated'.tr());
//           notifier.loadInsuranceClaims();
//         },
//       ),
//     );
//   }

//   void _viewClaimDetails(Bill claim) {
//     // Show claim details - you can expand this to show more details
//     SmartDialog.showToast('viewing_claim_details'.tr());
//   }
// }

// class _ClaimDetailItem extends StatelessWidget {
//   final IconData icon;
//   final String text;
//   final String value;

//   const _ClaimDetailItem({
//     required this.icon,
//     required this.text,
//     required this.value,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(icon, size: 16, color: AppColors.grey600),
//         const SizedBox(width: 4),
//         Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               text,
//               style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
//             ),
//             Text(
//               value,
//               style: AppTextStyles.bodySmall.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }
// }