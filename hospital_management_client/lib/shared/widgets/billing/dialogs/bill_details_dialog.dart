// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

// import '../../../../app/theme.dart';
// import '../../../../core/models/billing_model.dart';
// import '../../../../core/providers/billing_provider.dart';

// class BillDetailsDialog extends ConsumerStatefulWidget {
//   final Bill bill;

//   const BillDetailsDialog({
//     super.key,
//     required this.bill,
//   });

//   @override
//   ConsumerState<BillDetailsDialog> createState() => _BillDetailsDialogState();
// }

// class _BillDetailsDialogState extends ConsumerState<BillDetailsDialog> {
//   bool _isLoadingDetails = false;
//   Bill? _detailedBill;

//   @override
//   void initState() {
//     super.initState();
//     _loadBillDetails();
//   }

//   void _loadBillDetails() async {
//     if (widget.bill.items != null) {
//       // Already have details
//       setState(() {
//         _detailedBill = widget.bill;
//       });
//       return;
//     }

//     setState(() {
//       _isLoadingDetails = true;
//     });

//     final result = await ref
//         .read(billingProvider.notifier)
//         .getBillDetails(widget.bill.id);

//     setState(() {
//       _isLoadingDetails = false;
//     });

//     if (result.isSuccess) {
//       setState(() {
//         _detailedBill = result.data;
//       });
//     } else {
//       SmartDialog.showToast('error_loading_details'.tr());
//       // Fallback to basic bill info
//       setState(() {
//         _detailedBill = widget.bill;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final bill = _detailedBill ?? widget.bill;

//     return Dialog(
//       insetPadding: const EdgeInsets.all(20),
//       shape: RoundedRectangleBorder(
//         borderRadius: AppBorderRadius.borderRadiusXL,
//       ),
//       child: Container(
//         width: 800,
//         constraints: const BoxConstraints(maxHeight: 800),
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             _buildHeader(bill),
//             const SizedBox(height: 20),
//             _isLoadingDetails
//                 ? const Center(child: CircularProgressIndicator())
//                 : Expanded(
//                     child: SingleChildScrollView(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           _buildBillInfo(bill),
//                           const SizedBox(height: 20),
//                           _buildItemsList(bill),
//                           const SizedBox(height: 20),
//                           if (bill.transactions != null &&
//                               bill.transactions!.isNotEmpty)
//                             _buildTransactionsList(bill),
//                           const SizedBox(height: 20),
//                           _buildSummary(bill),
//                         ],
//                       ),
//                     ),
//                   ),
//             const SizedBox(height: 20),
//             _buildActionButtons(),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader(Bill bill) {
//     return Row(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: bill.statusColor.withValues(alpha:.1),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(
//             Icons.receipt_long,
//             color: bill.statusColor,
//             size: 24,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'bill_details'.tr(),
//                 style: AppTextStyles.heading2.copyWith(
//                   color: AppColors.grey800,
//                 ),
//               ),
//               Text(
//                 bill.billNumber,
//                 style: AppTextStyles.body.copyWith(
//                   color: AppColors.grey600,
//                 ),
//               ),
//             ],
//           ),
//         ),
//         IconButton(
//           icon: Container(
//             padding: const EdgeInsets.all(4),
//             decoration: BoxDecoration(
//               color: AppColors.grey200,
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Icon(Icons.close, size: 20),
//           ),
//           onPressed: () => SmartDialog.dismiss(),
//         ),
//       ],
//     );
//   }

//   Widget _buildBillInfo(Bill bill) {
//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'bill_information'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 12),
//             Wrap(
//               spacing: 20,
//               runSpacing: 12,
//               children: [
//                 _InfoItem(
//                   label: 'patient_name'.tr(),
//                   value: bill.patientName ?? 'Unknown',
//                 ),
//                 _InfoItem(
//                   label: 'patient_id'.tr(),
//                   value: bill.patientRecordId ?? 'N/A',
//                 ),
//                 _InfoItem(
//                   label: 'bill_date'.tr(),
//                   value: '${bill.billDate.day}/${bill.billDate.month}/${bill.billDate.year}',
//                 ),
//                 _InfoItem(
//                   label: 'due_date'.tr(),
//                   value: '${bill.dueDate.day}/${bill.dueDate.month}/${bill.dueDate.year}',
//                 ),
//                 _InfoItem(
//                   label: 'payment_status'.tr(),
//                   value: bill.statusDisplay,
//                   valueColor: bill.statusColor,
//                 ),
//                 _InfoItem(
//                   label: 'payment_method'.tr(),
//                   value: bill.paymentMethod.tr(),
//                 ),
//                 if (bill.hasInsurance) ...[
//                   _InfoItem(
//                     label: 'insurance_status'.tr(),
//                     value: bill.insuranceClaimStatus?.tr() ?? 'N/A',
//                   ),
//                   if (bill.insuranceClaimNumber != null)
//                     _InfoItem(
//                       label: 'insurance_provider'.tr(),
//                       value: bill.insuranceClaimNumber!,
//                     ),
//                 ],
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildItemsList(Bill bill) {
//     final items = bill.items ?? [];

//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'bill_items'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 12),
//             if (items.isEmpty)
//               Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Text(
//                   'no_items_found'.tr(),
//                   style: AppTextStyles.body.copyWith(color: AppColors.grey600),
//                 ),
//               )
//             else
//               Table(
//                 columnWidths: const {
//                   0: FlexColumnWidth(3),
//                   1: FlexColumnWidth(1),
//                   2: FlexColumnWidth(1),
//                   3: FlexColumnWidth(1),
//                 },
//                 children: [
//                   // Header
//                   TableRow(
//                     decoration: BoxDecoration(
//                       color: AppColors.grey100,
//                       borderRadius: const BorderRadius.only(
//                         topLeft: Radius.circular(8),
//                         topRight: Radius.circular(8),
//                       ),
//                     ),
//                     children: [
//                       _TableHeaderCell('description'.tr()),
//                       _TableHeaderCell('quantity'.tr()),
//                       _TableHeaderCell('unit_price'.tr()),
//                       _TableHeaderCell('total'.tr()),
//                     ],
//                   ),
//                   // Items
//                   ...items.map((item) => TableRow(
//                     decoration: BoxDecoration(
//                       border: Border(
//                         bottom: BorderSide(
//                           color: AppColors.grey200,
//                           width: 1,
//                         ),
//                       ),
//                     ),
//                     children: [
//                       _TableCell(item.serviceName),
//                       _TableCell(item.quantity.toStringAsFixed(0)),
//                       _TableCell('${item.unitPrice.toStringAsFixed(2)} SDG'),
//                       _TableCell('${item.totalPrice.toStringAsFixed(2)} SDG'),
//                     ],
//                   )),
//                 ],
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildTransactionsList(Bill bill) {
//     final transactions = bill.transactions ?? [];

//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'payment_history'.tr(),
//               style: AppTextStyles.body.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.grey800,
//               ),
//             ),
//             const SizedBox(height: 12),
//             if (transactions.isEmpty)
//               Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Text(
//                   'no_transactions'.tr(),
//                   style: AppTextStyles.body.copyWith(color: AppColors.grey600),
//                 ),
//               )
//             else
//               ...transactions.map((transaction) => _TransactionItem(
//                     transaction: transaction,
//                   )),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSummary(Bill bill) {
//     return Card(
//       color: AppColors.grey50,
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             _SummaryRow(
//               label: 'total_amount'.tr(),
//               value: '${bill.totalAmount.toStringAsFixed(2)} SDG',
//               isBold: false,
//             ),
//             _SummaryRow(
//               label: 'discount'.tr(),
//               value: '-${bill.discountAmount.toStringAsFixed(2)} SDG',
//               isBold: false,
//             ),
//             const Divider(),
//             _SummaryRow(
//               label: 'final_amount'.tr(),
//               value: '${bill.finalAmount.toStringAsFixed(2)} SDG',
//               isBold: true,
//             ),
//             _SummaryRow(
//               label: 'paid_amount'.tr(),
//               value: '${bill.paidAmount.toStringAsFixed(2)} SDG',
//               isBold: false,
//             ),
//             _SummaryRow(
//               label: 'balance_amount'.tr(),
//               value: '${bill.balanceAmount.toStringAsFixed(2)} SDG',
//               isBold: true,
//               valueColor: bill.balanceAmount > 0 ? AppColors.warning : AppColors.success,
//             ),
//             if (bill.hasInsurance) ...[
//               const Divider(),
//               _SummaryRow(
//                 label: 'insurance_paid'.tr(),
//                 value: '${bill.insurancePaidAmount.toStringAsFixed(2)} SDG',
//                 isBold: false,
//               ),
//             ],
//             if (bill.refundAmount > 0) ...[
//               const Divider(),
//               _SummaryRow(
//                 label: 'refunded_amount'.tr(),
//                 value: '-${bill.refundAmount.toStringAsFixed(2)} SDG',
//                 isBold: true,
//                 valueColor: AppColors.error,
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildActionButtons() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.end,
//       children: [
//         OutlinedButton(
//           onPressed: () => SmartDialog.dismiss(),
//           child: Text('close'.tr()),
//         ),
//       ],
//     );
//   }
// }

// class _InfoItem extends StatelessWidget {
//   final String label;
//   final String value;
//   final Color? valueColor;

//   const _InfoItem({
//     required this.label,
//     required this.value,
//     this.valueColor,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: AppTextStyles.caption.copyWith(
//             color: AppColors.grey600,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           value,
//           style: AppTextStyles.bodySmall.copyWith(
//             fontWeight: FontWeight.w600,
//             color: valueColor ?? AppColors.grey800,
//           ),
//         ),
//       ],
//     );
//   }
// }

// class _TableHeaderCell extends StatelessWidget {
//   final String text;

//   const _TableHeaderCell(this.text);

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.all(12),
//       child: Text(
//         text,
//         style: AppTextStyles.bodySmall.copyWith(
//           fontWeight: FontWeight.w700,
//           color: AppColors.grey800,
//         ),
//       ),
//     );
//   }
// }

// class _TableCell extends StatelessWidget {
//   final String text;

//   const _TableCell(this.text);

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.all(12),
//       child: Text(
//         text,
//         style: AppTextStyles.bodySmall.copyWith(
//           color: AppColors.grey800,
//         ),
//       ),
//     );
//   }
// }

// class _TransactionItem extends StatelessWidget {
//   final PaymentTransaction transaction;

//   const _TransactionItem({
//     required this.transaction,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: AppColors.grey50,
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Row(
//         children: [
//           Icon(
//             Icons.payment,
//             size: 20,
//             color: AppColors.success,
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   '${transaction.amount.toStringAsFixed(2)} SDG',
//                   style: AppTextStyles.bodySmall.copyWith(
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.grey800,
//                   ),
//                 ),
//                 Text(
//                   transaction.paymentMethod.tr(),
//                   style: AppTextStyles.caption.copyWith(
//                     color: AppColors.grey600,
//                   ),
//                 ),
//                 if (transaction.bankName != null)
//                   Text(
//                     transaction.bankName!,
//                     style: AppTextStyles.caption.copyWith(
//                       color: AppColors.grey600,
//                     ),
//                   ),
//               ],
//             ),
//           ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               Text(
//                 '${transaction.createdAt.day}/${transaction.createdAt.month}/${transaction.createdAt.year}',
//                 style: AppTextStyles.caption.copyWith(
//                   color: AppColors.grey600,
//                 ),
//               ),
//               Text(
//                 '${transaction.createdAt.hour}:${transaction.createdAt.minute.toString().padLeft(2, '0')}',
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

// class _SummaryRow extends StatelessWidget {
//   final String label;
//   final String value;
//   final bool isBold;
//   final Color? valueColor;

//   const _SummaryRow({
//     required this.label,
//     required this.value,
//     this.isBold = false,
//     this.valueColor,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             label,
//             style: isBold
//                 ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)
//                 : AppTextStyles.body,
//           ),
//           Text(
//             value,
//             style: (isBold ? AppTextStyles.body : AppTextStyles.bodySmall)
//                 .copyWith(
//               fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
//               color: valueColor ?? (isBold ? AppColors.grey800 : AppColors.grey800),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }