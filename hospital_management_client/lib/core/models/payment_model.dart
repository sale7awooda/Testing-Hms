// import 'package:hospital_management_client/core/models/billing_model.dart';
// import 'package:hospital_management_client/core/models/patients_model.dart';

// class Payment {
//   final int id;
//   final int billId;
//   final double amount;
//   final String paymentMethod;
//   final DateTime paymentDate;
//   final String? referenceNumber;
//   final String? notes;
//   final String status;
//   final DateTime createdAt;
//   final DateTime? updatedAt;
  
//   // Joined fields
//   final double? totalAmount;
//   final DateTime? billDate;
//   final int? patientId;
//   final String? patientName;
//   final String? patientNumber;
//   final double? totalPaid;
//   final List<BillItem>? items;
//   final double? balance;

//   Payment({
//     required this.id,
//     required this.billId,
//     required this.amount,
//     required this.paymentMethod,
//     required this.paymentDate,
//     this.referenceNumber,
//     this.notes,
//     required this.status,
//     required this.createdAt,
//     this.updatedAt,
//     this.totalAmount,
//     this.billDate,
//     this.patientId,
//     this.patientName,
//     this.patientNumber,
//     this.totalPaid,
//     this.items,
//     this.balance,
//   });

//   factory Payment.fromJson(Map<String, dynamic> json) {
//     return Payment(
//       id: json['id'],
//       billId: json['bill_id'],
//       amount: (json['amount'] as num).toDouble(),
//       paymentMethod: json['payment_method'],
//       paymentDate: DateTime.parse(json['payment_date']),
//       referenceNumber: json['reference_number'],
//       notes: json['notes'],
//       status: json['status'],
//       createdAt: DateTime.parse(json['created_at']),
//       updatedAt: json['updated_at'] != null 
//           ? DateTime.parse(json['updated_at']) 
//           : null,
//       totalAmount: json['total_amount'] != null 
//           ? (json['total_amount'] as num).toDouble() 
//           : null,
//       billDate: json['bill_date'] != null 
//           ? DateTime.parse(json['bill_date']) 
//           : null,
//       patientId: json['patient_id'],
//       patientName: json['patient_name'],
//       patientNumber: json['patient_number'],
//       totalPaid: json['total_paid'] != null 
//           ? (json['total_paid'] as num).toDouble() 
//           : null,
//       items: json['items'] != null 
//           ? (json['items'] as List).map((item) => BillItem.fromJson(item)).toList()
//           : null,
//       balance: json['balance'] != null 
//           ? (json['balance'] as num).toDouble() 
//           : null,
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'bill_id': billId,
//       'amount': amount,
//       'payment_method': paymentMethod,
//       'payment_date': paymentDate.toIso8601String().split('T')[0],
//       'reference_number': referenceNumber,
//       'notes': notes,
//     };
//   }
// }

// class PaymentsResponse {
//   final List<Payment> payments;
//   final Pagination pagination;

//   PaymentsResponse({
//     required this.payments,
//     required this.pagination,
//   });

//   factory PaymentsResponse.fromJson(Map<String, dynamic> json) {
//     return PaymentsResponse(
//       payments: (json['payments'] as List)
//           .map((payment) => Payment.fromJson(payment))
//           .toList(),
//       pagination: Pagination.fromJson(json['pagination']),
//     );
//   }
// }

// class PaymentStats {
//   final PaymentCategory today;
//   final PaymentCategory thisMonth;
//   final List<dynamic> byMethod;
//   final List<dynamic> dailyRevenue;

//   PaymentStats({
//     required this.today,
//     required this.thisMonth,
//     required this.byMethod,
//     required this.dailyRevenue,
//   });

//   factory PaymentStats.fromJson(Map<String, dynamic> json) {
//     return PaymentStats(
//       today: PaymentCategory.fromJson(json['today']),
//       thisMonth: PaymentCategory.fromJson(json['this_month']),
//       byMethod: json['by_method'],
//       dailyRevenue: json['daily_revenue'],
//     );
//   }
// }

// class PaymentCategory {
//   final int count;
//   final double amount;

//   PaymentCategory({
//     required this.count,
//     required this.amount,
//   });

//   factory PaymentCategory.fromJson(Map<String, dynamic> json) {
//     return PaymentCategory(
//       count: json['count'],
//       amount: (json['amount'] as num).toDouble(),
//     );
//   }
// }

// class Receipt {
//   final Payment payment;
//   final List<BillItem> items;
//   final double balance;

//   Receipt({
//     required this.payment,
//     required this.items,
//     required this.balance,
//   });

//   factory Receipt.fromJson(Map<String, dynamic> json) {
//     return Receipt(
//       payment: Payment.fromJson(json),
//       items: (json['items'] as List)
//           .map((item) => BillItem.fromJson(item))
//           .toList(),
//       balance: (json['balance'] as num).toDouble(),
//     );
//   }
// }