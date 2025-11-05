import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart'
    hide Pagination;
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/services/api_service.dart';

class BillingProvider extends StateNotifier<BillingState> {
  final Ref ref;
  final ApiService _apiService;

  CancelToken? _currentRequestToken;

  BillingProvider(this.ref)
      : _apiService = ApiService(),
        super(BillingState.initial());

  // Load bills with filters
  Future<void> loadBills({
    int page = 1,
    String status = '',
    int? patientId,
    String paymentMethod = '',
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      _cancelPendingRequests();

      state = state.copyWith(isLoading: true, error: '');

      final params = <String, dynamic>{
        'page': page,
        'limit': 10,
      };

      if (status.isNotEmpty) params['status'] = status;
      if (patientId != null) params['patient_id'] = patientId;
      if (paymentMethod.isNotEmpty) params['payment_method'] = paymentMethod;
      if (dateFrom != null) params['date_from'] = dateFrom;
      if (dateTo != null) params['date_to'] = dateTo;

      final response = await _apiService.get('/billing/bills',
          params: params, cancelToken: _currentRequestToken);

      final billsResponse = BillsResponse.fromJson(response.data);

      state = state.copyWith(
        bills: billsResponse.bills,
        pagination: billsResponse.pagination,
        isLoading: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading bills: ${e.toString()}',
      );
    }
  }

  // Generate bill from appointment
  Future<ApiResult<Bill>> generateBillFromAppointment(int appointmentId) async {
    try {
      final response = await _apiService.post(
          '/billing/generate-from-appointment',
          {'appointment_id': appointmentId});
      final bill = Bill.fromJson(response.data['bill']);

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error generating bill: ${e.toString()}');
    }
  }

  // Process complete payment with treasury tracking
  Future<ApiResult<Bill>> processPayment(
      int billId, Map<String, dynamic> paymentData) async {
    try {
      final response =
          await _apiService.post('/billing/bills/$billId/payment', paymentData);
      final bill = Bill.fromJson(response.data['bill']);

      // Update treasury records
      await _updateTreasuryRecords(bill, paymentData, 'income');

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error processing payment: ${e.toString()}');
    }
  }

  // Process refund with treasury tracking
  Future<ApiResult<Bill>> processRefund(
      int billId, Map<String, dynamic> refundData) async {
    try {
      final response =
          await _apiService.post('/billing/bills/$billId/refund', refundData);
      final bill = Bill.fromJson(response.data['bill']);

      // Update treasury records (deduct from treasury)
      await _updateTreasuryRecords(bill, refundData, 'expense');

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error processing refund: ${e.toString()}');
    }
  }

  // Update treasury records for payment/refund
  Future<void> _updateTreasuryRecords(
      Bill bill, Map<String, dynamic> transactionData, String type) async {
    try {
      final treasuryData = {
        'billing_id': bill.id,
        'patient_id': bill.patientId,
        'amount': transactionData['amount'],
        'type': type,
        'payment_method': transactionData['payment_method'],
        'bank_name': transactionData['bank_name'],
        'transaction_id': transactionData['transaction_id'],
        'reference_number': transactionData['reference_number'],
        'transaction_date': transactionData['transaction_date'],
        'notes': transactionData['notes'] ?? '',
      };

      await _apiService.post('/treasury/record-transaction', treasuryData);
    } catch (e) {
      debugPrint('Error updating treasury records: $e');
      // Don't throw error here as the main transaction already succeeded
    }
  }

  // Update bill details
  Future<ApiResult<Bill>> updateBill(
      int billId, Map<String, dynamic> updateData) async {
    try {
      final response =
          await _apiService.put('/billing/bills/$billId', updateData);
      final bill = Bill.fromJson(response.data['bill']);

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error updating bill: ${e.toString()}');
    }
  }

  // Get appointments without bills for billing purposes
  Future<ApiResult<List<Appointment>>> getAppointmentsForBilling({
    int page = 1,
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': 20,
        'has_bill': false, // Get appointments without bills
        'status': 'completed', // Only completed appointments
      };

      if (dateFrom != null) params['date_from'] = dateFrom;
      if (dateTo != null) params['date_to'] = dateTo;

      final response =
          await _apiService.get('/appointments/without-bills', params: params);
      final appointmentsData = response.data['appointments'] as List? ?? [];

      final appointments = appointmentsData
          .map<Appointment>(
              (appointmentJson) => Appointment.fromJson(appointmentJson))
          .toList();

      return ApiResult.success(appointments);
    } catch (e) {
      return ApiResult.error(
          'Error loading appointments for billing: ${e.toString()}');
    }
  }

  // Load insurance claims
  Future<void> loadInsuranceClaims({
    int page = 1,
    String status = '',
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      _cancelPendingRequests();

      state = state.copyWith(isLoadingClaims: true, error: '');

      final params = <String, dynamic>{
        'page': page,
        'limit': 10,
      };

      if (status.isNotEmpty) params['status'] = status;
      if (dateFrom != null) params['date_from'] = dateFrom;
      if (dateTo != null) params['date_to'] = dateTo;

      final response = await _apiService.get('/billing/insurance-claims',
          params: params, cancelToken: _currentRequestToken);

      final claimsResponse = InsuranceClaimsResponse.fromJson(response.data);

      state = state.copyWith(
        insuranceClaims: claimsResponse.claims,
        claimsPagination: claimsResponse.pagination,
        isLoadingClaims: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoadingClaims: false,
        error: 'Error loading insurance claims: ${e.toString()}',
      );
    }
  }

  // Get bill details
  Future<ApiResult<Bill>> getBillDetails(int billId) async {
    try {
      final response = await _apiService.get('/billing/bills/$billId/details');
      final bill = Bill.fromJson(response.data['bill']);
      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error loading bill details: ${e.toString()}');
    }
  }

  // Create manual bill (not linked to appointment)
  Future<ApiResult<Bill>> createManualBill({
    required int patientId,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    double discountAmount = 0,
    String notes = '',
    int dueDays = 7,
  }) async {
    try {
      final response = await _apiService.post('/billing/manual-bill', {
        'patient_id': patientId,
        'items': items,
        'total_amount': totalAmount,
        'discount_amount': discountAmount,
        'notes': notes,
        'due_days': dueDays,
      });

      final bill = Bill.fromJson(response.data['bill']);

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error creating manual bill: ${e.toString()}');
    }
  }

  // Update insurance claim status
  Future<ApiResult<InsuranceClaim>> updateInsuranceClaim(
      int claimId, Map<String, dynamic> updateData) async {
    try {
      final response = await _apiService.put(
          '/billing/insurance-claims/$claimId', updateData);
      final claim = InsuranceClaim.fromJson(response.data['claim']);

      // Refresh claims list
      unawaited(loadInsuranceClaims());

      return ApiResult.success(claim);
    } catch (e) {
      return ApiResult.error('Error updating insurance claim: ${e.toString()}');
    }
  }

  // Generate report
  Future<ApiResult<String>> generateReport({
    required String reportType,
    required DateTime startDate,
    required DateTime endDate,
    String format = 'pdf',
    bool includeDetails = true,
  }) async {
    try {
      final response = await _apiService.post('/billing/reports/generate', {
        'report_type': reportType,
        'start_date': startDate.toIso8601String().split('T')[0],
        'end_date': endDate.toIso8601String().split('T')[0],
        'format': format,
        'include_details': includeDetails,
      });

      return ApiResult.success(response.data['report_url']);
    } catch (e) {
      return ApiResult.error('Error generating report: ${e.toString()}');
    }
  }

  // Get report history
  Future<ApiResult<List<ReportHistory>>> getReportHistory() async {
    try {
      final response = await _apiService.get('/billing/reports/history');
      final history = (response.data['reports'] as List)
          .map((report) => ReportHistory.fromJson(report))
          .toList();
      return ApiResult.success(history);
    } catch (e) {
      return ApiResult.error('Error loading report history: ${e.toString()}');
    }
  }

  // Load billing statistics
  Future<ApiResult<BillingStats>> loadBillingStats() async {
    try {
      final response = await _apiService.get('/billing/stats');
      final stats = BillingStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading billing stats: ${e.toString()}');
    }
  }

  // Cancel bill
  Future<ApiResult<Bill>> cancelBill(int billId, String reason) async {
    try {
      final response = await _apiService
          .post('/billing/bills/$billId/cancel', {'reason': reason});
      final bill = Bill.fromJson(response.data['bill']);

      // Refresh bills list
      unawaited(loadBills());

      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error canceling bill: ${e.toString()}');
    }
  }

  // Send bill notification (email/SMS)
  Future<ApiResult<void>> sendBillNotification(
      int billId, String notificationType) async {
    try {
      await _apiService.post('/billing/bills/$billId/notify',
          {'notification_type': notificationType});

      return ApiResult.success(null);
    } catch (e) {
      return ApiResult.error('Error sending notification: ${e.toString()}');
    }
  }

  // Treasury methods
  Future<ApiResult<TreasuryDashboard>> getTreasuryDashboard({
    String? startDate,
    String? endDate,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (startDate != null) params['start_date'] = startDate;
      if (endDate != null) params['end_date'] = endDate;

      final response = await _apiService.get(
        '/billing/treasury/dashboard',
        params: params,
      );

      final dashboard = TreasuryDashboard.fromJson(response.data);
      return ApiResult.success(dashboard);
    } catch (e) {
      return ApiResult.error(
          'Error loading treasury dashboard: ${e.toString()}');
    }
  }

  Future<ApiResult<TreasuryTransaction>> recordExpense(
      Map<String, dynamic> expenseData) async {
    try {
      final response =
          await _apiService.post('/billing/treasury/expenses', expenseData);
      final expense = TreasuryTransaction.fromJson(response.data['expense']);
      return ApiResult.success(expense);
    } catch (e) {
      return ApiResult.error('Error recording expense: ${e.toString()}');
    }
  }

  Future<ApiResult<CashDrawer>> openCashDrawer(
      double openingBalance, String notes) async {
    try {
      final response = await _apiService.post('/billing/cash-drawer/open', {
        'opening_balance': openingBalance,
        'notes': notes,
      });
      final cashDrawer = CashDrawer.fromJson(response.data['cash_drawer']);
      return ApiResult.success(cashDrawer);
    } catch (e) {
      return ApiResult.error('Error opening cash drawer: ${e.toString()}');
    }
  }

  Future<ApiResult<CashDrawer>> closeCashDrawer(
      double actualCash, String notes) async {
    try {
      final response = await _apiService.post('/billing/cash-drawer/close', {
        'actual_cash': actualCash,
        'notes': notes,
      });
      final cashDrawer = CashDrawer.fromJson(response.data['cash_drawer']);
      return ApiResult.success(cashDrawer);
    } catch (e) {
      return ApiResult.error('Error closing cash drawer: ${e.toString()}');
    }
  }

  // Enhanced payment processing with treasury integration
  Future<ApiResult<Bill>> processPaymentWithTreasury(
      int billId, Map<String, dynamic> paymentData) async {
    try {
      final result = await processPayment(billId, paymentData);
      if (result.isSuccess) {
        // Refresh treasury data
        unawaited(getTreasuryDashboard());
      }
      return result;
    } catch (e) {
      return ApiResult.error('Error processing payment: ${e.toString()}');
    }
  }

  // Enhanced refund processing with treasury integration
  Future<ApiResult<Bill>> processRefundWithTreasury(
      int billId, Map<String, dynamic> refundData) async {
    try {
      final result = await processRefund(billId, refundData);
      if (result.isSuccess) {
        // Refresh treasury data
        unawaited(getTreasuryDashboard());
      }
      return result;
    } catch (e) {
      return ApiResult.error('Error processing refund: ${e.toString()}');
    }
  }

  void _cancelPendingRequests() {
    _currentRequestToken?.cancel();
    _currentRequestToken = CancelToken();
  }

  bool _isRequestCancelled(dynamic error) {
    return error is DioException && error.type == DioExceptionType.cancel;
  }

  @override
  void dispose() {
    _currentRequestToken?.cancel();
    super.dispose();
  }
}

class BillingState {
  final List<Bill> bills;
  final List<InsuranceClaim> insuranceClaims;
  final Pagination? pagination;
  final Pagination? claimsPagination;
  final bool isLoading;
  final bool isLoadingClaims;
  final String error;
  final BillingFilters filters;

  const BillingState({
    required this.bills,
    required this.insuranceClaims,
    this.pagination,
    this.claimsPagination,
    required this.isLoading,
    required this.isLoadingClaims,
    required this.error,
    required this.filters,
  });

  factory BillingState.initial() => const BillingState(
        bills: [],
        insuranceClaims: [],
        isLoading: false,
        isLoadingClaims: false,
        error: '',
        filters: BillingFilters(),
      );

  BillingState copyWith({
    List<Bill>? bills,
    List<InsuranceClaim>? insuranceClaims,
    Pagination? pagination,
    Pagination? claimsPagination,
    bool? isLoading,
    bool? isLoadingClaims,
    String? error,
    BillingFilters? filters,
  }) {
    return BillingState(
      bills: bills ?? this.bills,
      insuranceClaims: insuranceClaims ?? this.insuranceClaims,
      pagination: pagination ?? this.pagination,
      claimsPagination: claimsPagination ?? this.claimsPagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingClaims: isLoadingClaims ?? this.isLoadingClaims,
      error: error ?? this.error,
      filters: filters ?? this.filters,
    );
  }
}

class BillingFilters {
  final String status;
  final int? patientId;
  final String paymentMethod;
  final String? dateFrom;
  final String? dateTo;

  const BillingFilters({
    this.status = '',
    this.patientId,
    this.paymentMethod = '',
    this.dateFrom,
    this.dateTo,
  });

  BillingFilters copyWith({
    String? status,
    int? patientId,
    String? paymentMethod,
    String? dateFrom,
    String? dateTo,
  }) {
    return BillingFilters(
      status: status ?? this.status,
      patientId: patientId ?? this.patientId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      dateFrom: dateFrom ?? this.dateFrom,
      dateTo: dateTo ?? this.dateTo,
    );
  }

  bool get hasActiveFilters =>
      status.isNotEmpty ||
      patientId != null ||
      paymentMethod.isNotEmpty ||
      dateFrom != null ||
      dateTo != null;
}

// Provider declarations
final billingProvider =
    StateNotifierProvider<BillingProvider, BillingState>((ref) {
  return BillingProvider(ref);
});

final billingStatsProvider = FutureProvider<BillingStats>((ref) async {
  final result = await ref.read(billingProvider.notifier).loadBillingStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

// New providers for the separated functionality
final appointmentsForBillingProvider =
    FutureProvider.family<List<Appointment>, Map<String, dynamic>>(
        (ref, filters) async {
  final result =
      await ref.read(billingProvider.notifier).getAppointmentsForBilling(
            page: filters['page'] ?? 1,
            dateFrom: filters['date_from'],
            dateTo: filters['date_to'],
          );
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final generateBillProvider =
    FutureProvider.family<Bill, int>((ref, appointmentId) async {
  final result = await ref
      .read(billingProvider.notifier)
      .generateBillFromAppointment(appointmentId);
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final manualBillProvider =
    FutureProvider.family<Bill, Map<String, dynamic>>((ref, data) async {
  final result = await ref.read(billingProvider.notifier).createManualBill(
        patientId: data['patient_id'],
        items: data['items'],
        totalAmount: data['total_amount'],
        discountAmount: data['discount_amount'] ?? 0,
        notes: data['notes'] ?? '',
        dueDays: data['due_days'] ?? 7,
      );
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final billDetailsProvider =
    FutureProvider.family<Bill, int>((ref, billId) async {
  final result =
      await ref.read(billingProvider.notifier).getBillDetails(billId);
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});
// Additional providers for treasury
final treasuryDashboardProvider =
    FutureProvider.family<TreasuryDashboard, Map<String, dynamic>>(
        (ref, filters) async {
  final result = await ref.read(billingProvider.notifier).getTreasuryDashboard(
        startDate: filters['start_date'],
        endDate: filters['end_date'],
      );
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});

final cashDrawerProvider = FutureProvider<CashDrawer?>((ref) async {
  final dashboard = await ref.watch(treasuryDashboardProvider(const {}).future);
  return dashboard.cashDrawer;
});

class ApiResult<T> {
  final T? data;
  final String error;
  final bool isSuccess;

  ApiResult.success(this.data)
      : error = '',
        isSuccess = true;

  ApiResult.error(this.error)
      : data = null,
        isSuccess = false;
}
