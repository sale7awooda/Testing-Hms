import 'package:flutter/material.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';

// Add missing Pagination class if not exists
// class Pagination {
//   final int page;
//   final int limit;
//   final int total;
//   final int pages;

//   Pagination({
//     required this.page,
//     required this.limit,
//     required this.total,
//     required this.pages,
//   });

//   factory Pagination.fromJson(Map<String, dynamic> json) {
//     return Pagination(
//       page: json['page'],
//       limit: json['limit'],
//       total: json['total'],
//       pages: json['pages'],
//     );
//   }

//   bool get hasNext => page < pages;
//   bool get hasPrev => page > 1;
// }

class Bill {
  final int id;
  final int patientId;
  final int? appointmentId;
  final String billNumber;
  final DateTime billDate;
  final DateTime dueDate;
  final double totalAmount;
  final double discountAmount;
  final double finalAmount;
  final double paidAmount;
  final double balanceAmount;
  final String paymentStatus;
  final DateTime? paymentDate;
  final String? paymentMethod;
  final String? paymentReference;
  final String? bankName;
  final String? transactionId;
  final DateTime? transactionDate;
  final String? insuranceClaimNumber;
  final String insuranceClaimStatus;
  final double insurancePaidAmount;
  final double refundAmount;
  final String? refundReason;
  final DateTime? refundDate;
  final int? refundedById;
  final String? notes;
  final int createdById;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined fields
  final String? patientName;
  final String? patientRecordId;
  final String? appointmentType;
  final String? appointmentStatus;
  final String? createdByName;
  final List<BillItem>? items;
  final List<PaymentTransaction>? transactions;

  // In billing.dart - Update the Bill constructor
  Bill({
    required this.id,
    required this.patientId,
    this.appointmentId,
    required this.billNumber,
    required this.billDate,
    required this.dueDate,
    required this.totalAmount,
    required this.discountAmount,
    required this.finalAmount,
    required this.paidAmount,
    required this.balanceAmount,
    required this.paymentStatus,
    this.paymentDate,
    this.paymentMethod,
    this.paymentReference,
    this.bankName,
    this.transactionId,
    this.transactionDate,
    this.insuranceClaimNumber,
    required this.insuranceClaimStatus,
    required this.insurancePaidAmount,
    required this.refundAmount,
    this.refundReason,
    this.refundDate,
    this.refundedById,
    this.notes,
    required this.createdById,
    required this.createdAt,
    required this.updatedAt,
    this.patientName,
    this.patientRecordId,
    this.appointmentType,
    this.appointmentStatus,
    this.createdByName,
    this.items,
    this.transactions,
  });

  factory Bill.fromJson(Map<String, dynamic> json) {
    return Bill(
      id: json['id'],
      patientId: json['patient_id'],
      appointmentId: json['appointment_id'],
      billNumber: json['bill_number'],
      billDate: DateTime.parse(json['bill_date']),
      dueDate: DateTime.parse(json['due_date']),
      totalAmount: (json['total_amount'] as num).toDouble(),
      discountAmount: (json['discount_amount'] as num).toDouble(),
      finalAmount: (json['final_amount'] as num).toDouble(),
      paidAmount: (json['paid_amount'] as num).toDouble(),
      balanceAmount: (json['balance_amount'] as num).toDouble(),
      paymentStatus: json['payment_status'],
      paymentDate: json['payment_date'] != null
          ? DateTime.parse(json['payment_date'])
          : null,
      paymentMethod: json['payment_method'],
      paymentReference: json['payment_reference'],
      bankName: json['bank_name'],
      transactionId: json['transaction_id'],
      transactionDate: json['transaction_date'] != null
          ? DateTime.parse(json['transaction_date'])
          : null,
      insuranceClaimNumber: json['insurance_claim_number'],
      insuranceClaimStatus: json['insurance_claim_status'] ?? 'pending',
      insurancePaidAmount: (json['insurance_paid_amount'] as num).toDouble(),
      refundAmount: (json['refund_amount'] as num).toDouble(),
      refundReason: json['refund_reason'],
      refundDate: json['refund_date'] != null
          ? DateTime.parse(json['refund_date'])
          : null,
      refundedById: json['refunded_by_id'],
      notes: json['notes'],
      createdById: json['created_by_id'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      patientName: json['patient_name'],
      patientRecordId: json['patient_record_id'],
      appointmentType: json['appointment_type'],
      appointmentStatus: json['appointment_status'],
      createdByName: json['created_by_name'],
      items: json['items'] != null
          ? (json['items'] as List)
              .map((item) => BillItem.fromJson(item))
              .toList()
          : null,
      transactions: json['transactions'] != null
          ? (json['transactions'] as List)
              .map((tx) => PaymentTransaction.fromJson(tx))
              .toList()
          : null,
    );
  }

  // Helper methods
  bool get isPending => paymentStatus == 'pending';
  bool get isPaid => paymentStatus == 'paid';
  bool get isPartial => paymentStatus == 'partial';
  bool get isOverdue => paymentStatus == 'overdue';
  bool get isRefunded => paymentStatus == 'refunded';
  bool get isCancelled => paymentStatus == 'cancelled';

  bool get canProcessPayment => isPending || isPartial;
  bool get canProcessRefund => (isPaid || isPartial) && paidAmount > 0;
  bool get canCancel => isPending;

  Color get statusColor {
    switch (paymentStatus) {
      case 'pending':
        return Colors.orange;
      case 'paid':
        return Colors.green;
      case 'partial':
        return Colors.blue;
      case 'overdue':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String get statusDisplay {
    switch (paymentStatus) {
      case 'pending':
        return 'Pending';
      case 'paid':
        return 'Paid';
      case 'partial':
        return 'Partial';
      case 'overdue':
        return 'Overdue';
      case 'refunded':
        return 'Refunded';
      case 'cancelled':
        return 'Cancelled';
      default:
        return paymentStatus;
    }
  }

  // Calculate remaining amount
  double get remainingAmount => finalAmount - paidAmount;

  // Check if bill is fully paid
  bool get isFullyPaid => paidAmount >= finalAmount;
}

class BillItem {
  final int id;
  final int billId;
  final String serviceType;
  final int? serviceId;
  final String serviceName;
  final String description;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  BillItem({
    required this.id,
    required this.billId,
    required this.serviceType,
    this.serviceId,
    required this.serviceName,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory BillItem.fromJson(Map<String, dynamic> json) {
    return BillItem(
      id: json['id'],
      billId: json['billing_id'],
      serviceType: json['service_type'],
      serviceId: json['service_id'],
      serviceName: json['service_name'],
      description: json['description'] ?? '',
      quantity: json['quantity'],
      unitPrice: (json['unit_price'] as num).toDouble(),
      totalPrice: (json['total_price'] as num).toDouble(),
    );
  }
}

class PaymentTransaction {
  final int id;
  final int billingId;
  final double amount;
  final String paymentMethod;
  final String? bankName;
  final String? transactionId;
  final String? referenceNumber;
  final DateTime? transactionDate;
  final String? notes;
  final int createdById;
  final DateTime createdAt;

  PaymentTransaction({
    required this.id,
    required this.billingId,
    required this.amount,
    required this.paymentMethod,
    this.bankName,
    this.transactionId,
    this.referenceNumber,
    this.transactionDate,
    this.notes,
    required this.createdById,
    required this.createdAt,
  });

  factory PaymentTransaction.fromJson(Map<String, dynamic> json) {
    return PaymentTransaction(
      id: json['id'],
      billingId: json['billing_id'],
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: json['payment_method'],
      bankName: json['bank_name'],
      transactionId: json['transaction_id'],
      referenceNumber: json['reference_number'],
      transactionDate: json['transaction_date'] != null
          ? DateTime.parse(json['transaction_date'])
          : null,
      notes: json['notes'],
      createdById: json['created_by_id'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class InsuranceClaim {
  final int id;
  final int billingId;
  final String claimNumber;
  final String insuranceCompany;
  final String? policyNumber;
  final double claimedAmount;
  final double approvedAmount;
  final String status;
  final DateTime? submissionDate;
  final DateTime? approvalDate;
  final DateTime? paymentDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined fields
  final String? billNumber;
  final String? patientName;
  final String? patientRecordId;
  final double? totalAmount;

  InsuranceClaim({
    required this.id,
    required this.billingId,
    required this.claimNumber,
    required this.insuranceCompany,
    this.policyNumber,
    required this.claimedAmount,
    required this.approvedAmount,
    required this.status,
    this.submissionDate,
    this.approvalDate,
    this.paymentDate,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.billNumber,
    this.patientName,
    this.patientRecordId,
    this.totalAmount,
  });

  factory InsuranceClaim.fromJson(Map<String, dynamic> json) {
    return InsuranceClaim(
      id: json['id'],
      billingId: json['billing_id'],
      claimNumber: json['claim_number'],
      insuranceCompany: json['insurance_company'],
      policyNumber: json['policy_number'],
      claimedAmount: (json['claimed_amount'] as num).toDouble(),
      approvedAmount: (json['approved_amount'] as num).toDouble(),
      status: json['status'],
      submissionDate: json['submission_date'] != null
          ? DateTime.parse(json['submission_date'])
          : null,
      approvalDate: json['approval_date'] != null
          ? DateTime.parse(json['approval_date'])
          : null,
      paymentDate: json['payment_date'] != null
          ? DateTime.parse(json['payment_date'])
          : null,
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      billNumber: json['bill_number'],
      patientName: json['patient_name'],
      patientRecordId: json['patient_record_id'],
      totalAmount: json['total_amount'] != null
          ? (json['total_amount'] as num).toDouble()
          : null,
    );
  }

  bool get isPending => status == 'pending';
  bool get isSubmitted => status == 'submitted';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isPaid => status == 'paid';
  bool get isClaimed => status == 'claimed';

  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'submitted':
        return Colors.blue;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'paid':
        return Colors.green;
      case 'claimed':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'submitted':
        return 'Submitted';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'paid':
        return 'Paid';
      case 'claimed':
        return 'Claimed';
      default:
        return status;
    }
  }
}

class BillingStats {
  final BillingCategory pending;
  final BillingCategory paid;
  final BillingCategory overdue;
  final BillingCategory refunded;
  final double totalRevenue;
  final double todayRevenue;

  BillingStats({
    required this.pending,
    required this.paid,
    required this.overdue,
    required this.refunded,
    required this.totalRevenue,
    required this.todayRevenue,
  });

  factory BillingStats.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'];
    return BillingStats(
      pending: BillingCategory.fromJson(stats['pending']),
      paid: BillingCategory.fromJson(stats['paid']),
      overdue: BillingCategory.fromJson(stats['overdue']),
      refunded: BillingCategory.fromJson(stats['refunded']),
      totalRevenue: (stats['total_revenue'] as num).toDouble(),
      todayRevenue: (stats['today_revenue'] as num).toDouble(),
    );
  }
}

class BillingCategory {
  final int count;
  final double amount;

  BillingCategory({
    required this.count,
    required this.amount,
  });

  factory BillingCategory.fromJson(Map<String, dynamic> json) {
    return BillingCategory(
      count: json['count'],
      amount: (json['amount'] as num).toDouble(),
    );
  }
}

class BillsResponse {
  final List<Bill> bills;
  final Pagination pagination;

  BillsResponse({
    required this.bills,
    required this.pagination,
  });

  factory BillsResponse.fromJson(Map<String, dynamic> json) {
    return BillsResponse(
      bills:
          (json['bills'] as List).map((bill) => Bill.fromJson(bill)).toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class InsuranceClaimsResponse {
  final List<InsuranceClaim> claims;
  final Pagination pagination;

  InsuranceClaimsResponse({
    required this.claims,
    required this.pagination,
  });

  factory InsuranceClaimsResponse.fromJson(Map<String, dynamic> json) {
    return InsuranceClaimsResponse(
      claims: (json['claims'] as List)
          .map((claim) => InsuranceClaim.fromJson(claim))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class ReportHistory {
  final int id;
  final String reportType;
  final String reportName;
  final DateTime generatedAt;
  final String format;
  final String downloadUrl;
  final String generatedBy;

  ReportHistory({
    required this.id,
    required this.reportType,
    required this.reportName,
    required this.generatedAt,
    required this.format,
    required this.downloadUrl,
    required this.generatedBy,
  });

  factory ReportHistory.fromJson(Map<String, dynamic> json) {
    return ReportHistory(
      id: json['id'],
      reportType: json['report_type'],
      reportName: json['report_name'],
      generatedAt: DateTime.parse(json['generated_at']),
      format: json['format'],
      downloadUrl: json['download_url'],
      generatedBy: json['generated_by'],
    );
  }
}

class TreasuryTransaction {
  final int id;
  final String transactionType; // 'income', 'expense', 'refund', 'adjustment'
  final String category;
  final double amount;
  final String paymentMethod;
  final String referenceNumber;
  final String description;
  final int? billingId;
  final int? patientId;
  final int? appointmentId;
  final String? bankName;
  final DateTime transactionDate;
  final String status;
  final DateTime? reconciledAt;
  final int? reconciledById;
  final String? notes;
  final int createdById;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined fields
  final String? patientName;
  final String? billNumber;
  final String? createdByName;

  TreasuryTransaction({
    required this.id,
    required this.transactionType,
    required this.category,
    required this.amount,
    required this.paymentMethod,
    required this.referenceNumber,
    required this.description,
    this.billingId,
    this.patientId,
    this.appointmentId,
    this.bankName,
    required this.transactionDate,
    required this.status,
    this.reconciledAt,
    this.reconciledById,
    this.notes,
    required this.createdById,
    required this.createdAt,
    required this.updatedAt,
    this.patientName,
    this.billNumber,
    this.createdByName,
  });

  factory TreasuryTransaction.fromJson(Map<String, dynamic> json) {
    return TreasuryTransaction(
      id: json['id'],
      transactionType: json['transaction_type'],
      category: json['category'],
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: json['payment_method'],
      referenceNumber: json['reference_number'],
      description: json['description'],
      billingId: json['billing_id'],
      patientId: json['patient_id'],
      appointmentId: json['appointment_id'],
      bankName: json['bank_name'],
      transactionDate: DateTime.parse(json['transaction_date']),
      status: json['status'],
      reconciledAt: json['reconciled_at'] != null
          ? DateTime.parse(json['reconciled_at'])
          : null,
      reconciledById: json['reconciled_by_id'],
      notes: json['notes'],
      createdById: json['created_by_id'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      patientName: json['patient_name'],
      billNumber: json['bill_number'],
      createdByName: json['created_by_name'],
    );
  }

  bool get isIncome => transactionType == 'income';
  bool get isExpense => transactionType == 'expense';
  bool get isRefund => transactionType == 'refund';

  Color get typeColor {
    switch (transactionType) {
      case 'income':
        return Colors.green;
      case 'expense':
        return Colors.red;
      case 'refund':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData get typeIcon {
    switch (transactionType) {
      case 'income':
        return Icons.arrow_downward;
      case 'expense':
        return Icons.arrow_upward;
      case 'refund':
        return Icons.refresh;
      default:
        return Icons.attach_money;
    }
  }
}

class CashDrawer {
  final int id;
  final DateTime date;
  final double openingBalance;
  final double? closingBalance;
  final double totalCashSales;
  final double totalCashRefunds;
  final double expectedCash;
  final double actualCash;
  final double discrepancy;
  final String status;
  final int openedById;
  final int? closedById;
  final DateTime openedAt;
  final DateTime? closedAt;
  final String? notes;

  // Joined fields
  final String? openedByName;
  final String? closedByName;

  CashDrawer({
    required this.id,
    required this.date,
    required this.openingBalance,
    this.closingBalance,
    required this.totalCashSales,
    required this.totalCashRefunds,
    required this.expectedCash,
    required this.actualCash,
    required this.discrepancy,
    required this.status,
    required this.openedById,
    this.closedById,
    required this.openedAt,
    this.closedAt,
    this.notes,
    this.openedByName,
    this.closedByName,
  });

  factory CashDrawer.fromJson(Map<String, dynamic> json) {
    return CashDrawer(
      id: json['id'],
      date: DateTime.parse(json['date']),
      openingBalance: (json['opening_balance'] as num).toDouble(),
      closingBalance: json['closing_balance'] != null
          ? (json['closing_balance'] as num).toDouble()
          : null,
      totalCashSales: (json['total_cash_sales'] as num).toDouble(),
      totalCashRefunds: (json['total_cash_refunds'] as num).toDouble(),
      expectedCash: (json['expected_cash'] as num).toDouble(),
      actualCash: (json['actual_cash'] as num).toDouble(),
      discrepancy: (json['discrepancy'] as num).toDouble(),
      status: json['status'],
      openedById: json['opened_by_id'],
      closedById: json['closed_by_id'],
      openedAt: DateTime.parse(json['opened_at']),
      closedAt:
          json['closed_at'] != null ? DateTime.parse(json['closed_at']) : null,
      notes: json['notes'],
      openedByName: json['opened_by_name'],
      closedByName: json['closed_by_name'],
    );
  }

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';
  bool get isReconciled => status == 'reconciled';
}

class TreasuryDashboard {
  final BalanceSummary balanceSummary;
  final List<DailyTransaction> dailyTransactions;
  final List<PaymentMethodSummary> paymentMethodSummary;
  final List<CategorySummary> categorySummary;
  final CashDrawer? cashDrawer;

  TreasuryDashboard({
    required this.balanceSummary,
    required this.dailyTransactions,
    required this.paymentMethodSummary,
    required this.categorySummary,
    this.cashDrawer,
  });

  factory TreasuryDashboard.fromJson(Map<String, dynamic> json) {
    final dashboard = json['dashboard'];
    return TreasuryDashboard(
      balanceSummary: BalanceSummary.fromJson(dashboard['balance_summary']),
      dailyTransactions: (dashboard['daily_transactions'] as List)
          .map((tx) => DailyTransaction.fromJson(tx))
          .toList(),
      paymentMethodSummary: (dashboard['payment_method_summary'] as List)
          .map((pms) => PaymentMethodSummary.fromJson(pms))
          .toList(),
      categorySummary: (dashboard['category_summary'] as List)
          .map((cs) => CategorySummary.fromJson(cs))
          .toList(),
      cashDrawer: dashboard['cash_drawer'] != null
          ? CashDrawer.fromJson(dashboard['cash_drawer'])
          : null,
    );
  }
}

class BalanceSummary {
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;

  BalanceSummary({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netBalance,
  });

  factory BalanceSummary.fromJson(Map<String, dynamic> json) {
    return BalanceSummary(
      totalIncome: (json['total_income'] as num).toDouble(),
      totalExpenses: (json['total_expenses'] as num).toDouble(),
      netBalance: (json['net_balance'] as num).toDouble(),
    );
  }
}

class DailyTransaction {
  final DateTime date;
  final double dailyIncome;
  final double dailyExpenses;

  DailyTransaction({
    required this.date,
    required this.dailyIncome,
    required this.dailyExpenses,
  });

  factory DailyTransaction.fromJson(Map<String, dynamic> json) {
    return DailyTransaction(
      date: DateTime.parse(json['date']),
      dailyIncome: (json['daily_income'] as num).toDouble(),
      dailyExpenses: (json['daily_expenses'] as num).toDouble(),
    );
  }
}

class PaymentMethodSummary {
  final String paymentMethod;
  final int transactionCount;
  final double totalAmount;

  PaymentMethodSummary({
    required this.paymentMethod,
    required this.transactionCount,
    required this.totalAmount,
  });

  factory PaymentMethodSummary.fromJson(Map<String, dynamic> json) {
    return PaymentMethodSummary(
      paymentMethod: json['payment_method'],
      transactionCount: json['transaction_count'],
      totalAmount: (json['total_amount'] as num).toDouble(),
    );
  }
}

class CategorySummary {
  final String category;
  final String transactionType;
  final int transactionCount;
  final double totalAmount;

  CategorySummary({
    required this.category,
    required this.transactionType,
    required this.transactionCount,
    required this.totalAmount,
  });

  factory CategorySummary.fromJson(Map<String, dynamic> json) {
    return CategorySummary(
      category: json['category'],
      transactionType: json['transaction_type'],
      transactionCount: json['transaction_count'],
      totalAmount: (json['total_amount'] as num).toDouble(),
    );
  }
}
