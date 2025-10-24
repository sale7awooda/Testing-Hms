import 'package:hospital_management_client/core/models/patients_model.dart';

class Bill {
  final int id;
  final int patientId;
  final DateTime billDate;
  final DateTime dueDate;
  final DateTime? paidDate;
  final double totalAmount;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Joined fields
  final String? patientName;
  final String? patientNumber;
  final String? phone;
  final String? address;
  final double? calculatedTotal;
  final List<BillItem>? items;

  Bill({
    required this.id,
    required this.patientId,
    required this.billDate,
    required this.dueDate,
    this.paidDate,
    required this.totalAmount,
    this.notes,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.patientName,
    this.patientNumber,
    this.phone,
    this.address,
    this.calculatedTotal,
    this.items,
  });

  factory Bill.fromJson(Map<String, dynamic> json) {
    return Bill(
      id: json['id'],
      patientId: json['patient_id'],
      billDate: DateTime.parse(json['bill_date']),
      dueDate: DateTime.parse(json['due_date']),
      paidDate: json['paid_date'] != null 
          ? DateTime.parse(json['paid_date']) 
          : null,
      totalAmount: (json['total_amount'] as num).toDouble(),
      notes: json['notes'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
      patientName: json['full_name'],
      patientNumber: json['patient_id'],
      phone: json['phone'],
      address: json['address'],
      calculatedTotal: json['calculated_total'] != null 
          ? (json['calculated_total'] as num).toDouble() 
          : null,
      items: json['items'] != null 
          ? (json['items'] as List).map((item) => BillItem.fromJson(item)).toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'bill_date': billDate.toIso8601String().split('T')[0],
      'due_date': dueDate.toIso8601String().split('T')[0],
      'total_amount': totalAmount,
      'notes': notes,
    };
  }
}

class BillItem {
  final int id;
  final int billId;
  final String description;
  final int quantity;
  final double unitPrice;
  final double amount;

  BillItem({
    required this.id,
    required this.billId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
  });

  factory BillItem.fromJson(Map<String, dynamic> json) {
    return BillItem(
      id: json['id'],
      billId: json['bill_id'],
      description: json['description'],
      quantity: json['quantity'],
      unitPrice: (json['unit_price'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'description': description,
      'quantity': quantity,
      'unit_price': unitPrice,
      'amount': amount,
    };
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
      bills: (json['bills'] as List)
          .map((bill) => Bill.fromJson(bill))
          .toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}

class BillingStats {
  final BillingCategory pending;
  final BillingCategory paid;
  final BillingCategory overdue;
  final double totalRevenue;

  BillingStats({
    required this.pending,
    required this.paid,
    required this.overdue,
    required this.totalRevenue,
  });

  factory BillingStats.fromJson(Map<String, dynamic> json) {
    return BillingStats(
      pending: BillingCategory.fromJson(json['pending']),
      paid: BillingCategory.fromJson(json['paid']),
      overdue: BillingCategory.fromJson(json['overdue']),
      totalRevenue: (json['total_revenue'] as num).toDouble(),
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