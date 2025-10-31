// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
// import 'package:hospital_management_client/shared/widgets/billing/dialogs/bill_details_dialog.dart';
// import 'package:hospital_management_client/shared/widgets/billing/dialogs/payment_dialog.dart';
// import 'package:hospital_management_client/shared/widgets/billing/dialogs/refund_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class BillsTab extends ConsumerStatefulWidget {
//   const BillsTab({super.key});

//   @override
//   ConsumerState<BillsTab> createState() => _BillsTabState();
// }

// class _BillsTabState extends ConsumerState<BillsTab> {
//   final ScrollController _scrollController = ScrollController();

//   @override
//   void initState() {
//     super.initState();
//     _loadInitialData();
//   }

//   void _loadInitialData() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(billingProvider.notifier).loadBills();
//     });
//   }

//   void _loadMore() {
//     final state = ref.read(billingProvider);
//     final pagination = state.pagination;
//     if (pagination != null && 
//         state.pagination!.page < pagination.pages && 
//         !state.isLoading) {
//       ref.read(billingProvider.notifier).loadBills(
//         page: state.pagination!.page + 1,
//         status: state.filters.status,
//         patientId: state.filters.patientId,
//         billDate: state.filters.billDate,
//         paymentMethod: state.filters.paymentMethod,
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final state = ref.watch(billingProvider);
//     final notifier = ref.read(billingProvider.notifier);

//     return Column(
//       children: [
//         // Filters
//         _buildFilters(state, notifier),
        
//         // Bills List
//         Expanded(
//           child: RefreshIndicator(
//             onRefresh: () async {
//               await notifier.loadBills();
//             },
//             child: _buildBillsList(state, notifier),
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
//               'filters'.tr(),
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
//                 FilterChip(
//                   label: Text('status'.tr()),
//                   selected: state.filters.status.isNotEmpty,
//                   onSelected: (selected) {
//                     if (!selected) {
//                       notifier.loadBills(status: '');
//                     }
//                   },
//                 ),
                
//                 // Payment Method Filter
//                 FilterChip(
//                   label: Text('payment_method'.tr()),
//                   selected: state.filters.paymentMethod?.isNotEmpty == true,
//                   onSelected: (selected) {
//                     if (!selected) {
//                       notifier.loadBills(paymentMethod: '');
//                     }
//                   },
//                 ),

//                 // Clear Filters
//                 if (state.filters.hasActiveFilters)
//                   ActionChip(
//                     label: Text('clear_filters'.tr()),
//                     onPressed: () => notifier.resetFilters(),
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

//   Widget _buildBillsList(BillingState state, BillingProvider notifier) {
//     if (state.isLoading && state.bills.isEmpty) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     if (state.bills.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.receipt_long_outlined,
//               size: 64,
//               color: AppColors.grey400,
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'no_bills_found'.tr(),
//               style: AppTextStyles.heading3.copyWith(color: AppColors.grey600),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'bills_will_appear_here'.tr(),
//               style: AppTextStyles.body.copyWith(color: AppColors.grey400),
//             ),
//             const SizedBox(height: 16),
//             FilledButton(
//               onPressed: () => notifier.loadBills(),
//               child: Text('refresh'.tr()),
//             ),
//           ],
//         ),
//       );
//     }

//     return Column(
//       children: [
//         // Summary
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//           child: Row(
//             children: [
//               Text(
//                 '${state.bills.length} ${'bills'.tr().toLowerCase()}',
//                 style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
//               ),
//               const Spacer(),
//               if (state.pagination != null)
//                 Text(
//                   'page_info'.tr(args: [
//                     state.pagination!.page.toString(),
//                     state.pagination!.pages.toString()
//                   ]),
//                   style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
//                 ),
//             ],
//           ),
//         ),

//         // Bills List
//         Expanded(
//           child: ListView.builder(
//             controller: _scrollController
//               ..addListener(() {
//                 if (_scrollController.position.pixels ==
//                     _scrollController.position.maxScrollExtent) {
//                   _loadMore();
//                 }
//               }),
//             itemCount: state.bills.length + (state.isLoading ? 1 : 0),
//             itemBuilder: (context, index) {
//               if (index == state.bills.length) {
//                 return const Padding(
//                   padding: EdgeInsets.all(16),
//                   child: Center(child: CircularProgressIndicator()),
//                 );
//               }

//               final bill = state.bills[index];
//               return _BillCard(bill: bill, onTap: () => _showBillDetails(bill));
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   void _showBillDetails(Bill bill) {
//     SmartDialog.show(
//       builder: (context) => BillDetailsDialog(bill: bill),
//     );
//   }
// }

// class _BillCard extends ConsumerWidget {
//   final Bill bill;
//   final VoidCallback onTap;

//   const _BillCard({
//     required this.bill,
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final notifier = ref.read(billingProvider.notifier);

//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(AppBorderRadius.xl),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Header
//               Row(
//                 children: [
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           bill.billNumber,
//                           style: AppTextStyles.body.copyWith(
//                             fontWeight: FontWeight.w700,
//                             color: AppColors.grey800,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           bill.patientName ?? 'Unknown Patient',
//                           style: AppTextStyles.body.copyWith(
//                             color: AppColors.grey800,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                     decoration: BoxDecoration(
//                       color: bill.statusColor.withValues(alpha:0.1),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: bill.statusColor),
//                     ),
//                     child: Text(
//                       bill.statusDisplay,
//                       style: AppTextStyles.bodySmall.copyWith(
//                         color: bill.statusColor,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 12),

//               // Details
//               Row(
//                 children: [
//                   _DetailItem(
//                     icon: Icons.calendar_today,
//                     text: 'bill_date'.tr(),
//                     value: '${bill.billDate.day}/${bill.billDate.month}/${bill.billDate.year}',
//                   ),
//                   const SizedBox(width: 16),
//                   _DetailItem(
//                     icon: Icons.attach_money,
//                     text: 'amount'.tr(),
//                     value: '${bill.finalAmount.toStringAsFixed(2)} SDG',
//                   ),
//                   const SizedBox(width: 16),
//                   _DetailItem(
//                     icon: Icons.payment,
//                     text: 'method'.tr(),
//                     value: bill.paymentMethod.tr(),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 12),

//               // Payment Info
//               if (bill.isPartial || bill.isPaid) ...[
//                 Row(
//                   children: [
//                     _PaymentInfoItem(
//                       label: 'paid'.tr(),
//                       value: '${bill.paidAmount.toStringAsFixed(2)} SDG',
//                       color: AppColors.success,
//                     ),
//                     const SizedBox(width: 16),
//                     _PaymentInfoItem(
//                       label: 'balance'.tr(),
//                       value: '${bill.balanceAmount.toStringAsFixed(2)} SDG',
//                       color: bill.balanceAmount > 0 ? AppColors.warning : AppColors.success,
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 12),
//               ],

//               // Actions
//               Row(
//                 children: [
//                   if (bill.isPending || bill.isPartial)
//                     FilledButton.icon(
//                       onPressed: () => _processPayment(bill, notifier),
//                       icon: const Icon(Icons.payment, size: 16),
//                       label: Text('process_payment'.tr()),
//                       style: FilledButton.styleFrom(
//                         backgroundColor: AppColors.success,
//                         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                       ),
//                     ),
                  
//                   if (bill.isPaid && bill.refundAmount == 0)
//                     FilledButton.icon(
//                       onPressed: () => _processRefund(bill, notifier),
//                       icon: const Icon(Icons.refresh, size: 16),
//                       label: Text('refund'.tr()),
//                       style: FilledButton.styleFrom(
//                         backgroundColor: AppColors.warning,
//                         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                       ),
//                     ),

//                   const Spacer(),

//                   IconButton(
//                     onPressed: onTap,
//                     icon: const Icon(Icons.visibility_outlined),
//                     tooltip: 'view_details'.tr(),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   void _processPayment(Bill bill, BillingProvider notifier) {
//     SmartDialog.show(
//       builder: (context) => PaymentDialog(
//         bill: bill,
//         onPaymentSuccess: () {
//           SmartDialog.showToast('payment_processed_successfully'.tr());
//           notifier.loadBills();
//         },
//       ),
//     );
//   }

//   void _processRefund(Bill bill, BillingProvider notifier) {
//     SmartDialog.show(
//       builder: (context) => RefundDialog(
//         bill: bill,
//         onRefundSuccess: () {
//           SmartDialog.showToast('refund_processed_successfully'.tr());
//           notifier.loadBills();
//         },
//       ),
//     );
//   }
// }

// class _DetailItem extends StatelessWidget {
//   final IconData icon;
//   final String text;
//   final String value;

//   const _DetailItem({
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

// class _PaymentInfoItem extends StatelessWidget {
//   final String label;
//   final String value;
//   final Color color;

//   const _PaymentInfoItem({
//     required this.label,
//     required this.value,
//     required this.color,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
//         ),
//         Text(
//           value,
//           style: AppTextStyles.bodySmall.copyWith(
//             fontWeight: FontWeight.w700,
//             color: color,
//           ),
//         ),
//       ],
//     );
//   }
// }