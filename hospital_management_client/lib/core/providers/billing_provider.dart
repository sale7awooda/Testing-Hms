// lib/core/providers/billing_provider.dart - FIXED VERSION
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart'
    hide Pagination;
import 'package:hospital_management_client/core/models/billing_model.dart';
import 'package:hospital_management_client/core/models/common_models.dart'
    hide Pagination;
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

  // Generate bill from appointment - FIXED RETURN TYPE
  Future<ApiResult<Bill>> generateBillFromAppointment(int appointmentId) async {
    try {
      final response = await _apiService.post(
          '/billing/generate-from-appointment',
          {'appointment_id': appointmentId});

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        // Refresh bills list
        unawaited(loadBills());
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to generate bill');
      }
    } catch (e) {
      return ApiResult.error('Error generating bill: ${e.toString()}');
    }
  }

  // Process payment for appointment (combines bill creation + payment) - FIXED
  Future<ApiResult<Map<String, dynamic>>> processAppointmentPayment({
    required int appointmentId,
    required Map<String, dynamic> paymentData,
  }) async {
    try {
      final response = await _apiService.post(
        '/billing/process-appointment-payment',
        {
          'appointment_id': appointmentId,
          'payment_data': paymentData,
        },
      );

      if (response.data['success'] == true) {
        // Handle potential bill number format conversion
        final appointmentData = response.data['appointment'];
        final billData = response.data['bill'];

        // Ensure bill number has consistent format
        if (billData['bill_number'] != null &&
            !billData['bill_number'].toString().startsWith('BILL-')) {
          billData['bill_number'] = 'BILL-${billData['bill_number']}';
        }

        final appointment = Appointment.fromJson(appointmentData);
        final bill = Bill.fromJson(billData);

        unawaited(loadBills());

        return ApiResult.success({
          'appointment': appointment,
          'bill': bill,
        });
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Payment processing failed');
      }
    } catch (e) {
      return ApiResult.error('Error processing payment: ${e.toString()}');
    }
  }

  // Process payment for existing bill - FIXED
  Future<ApiResult<Bill>> processPayment(
      int billId, Map<String, dynamic> paymentData) async {
    try {
      final response =
          await _apiService.post('/billing/bills/$billId/payment', paymentData);

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        // Refresh bills list
        unawaited(loadBills());
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(response.data['error'] ?? 'Payment failed');
      }
    } catch (e) {
      return ApiResult.error('Error processing payment: ${e.toString()}');
    }
  }

  // Process refund with treasury tracking - FIXED
  Future<ApiResult<Bill>> processRefund(
      int billId, Map<String, dynamic> refundData) async {
    try {
      final response =
          await _apiService.post('/billing/bills/$billId/refund', refundData);

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        // Refresh bills list
        unawaited(loadBills());
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(response.data['error'] ?? 'Refund failed');
      }
    } catch (e) {
      return ApiResult.error('Error processing refund: ${e.toString()}');
    }
  }

  // Update bill details - FIXED
  Future<ApiResult<Bill>> updateBill(
      int billId, Map<String, dynamic> updateData) async {
    try {
      final response =
          await _apiService.put('/billing/bills/$billId', updateData);

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        // Refresh bills list
        unawaited(loadBills());
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(response.data['error'] ?? 'Update failed');
      }
    } catch (e) {
      return ApiResult.error('Error updating bill: ${e.toString()}');
    }
  }

  // Get appointments without bills for billing purposes - FIXED RETURN TYPE
  Future<ApiResult<List<Appointment>>> getAppointmentsForBilling({
    int page = 1,
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': 20,
      };

      if (dateFrom != null) params['date_from'] = dateFrom;
      if (dateTo != null) params['date_to'] = dateTo;

      final response = await _apiService
          .get('/billing/appointments/without-bills', params: params);

      if (response.data['success'] == true) {
        final appointmentsData = response.data['appointments'] as List? ?? [];
        final appointments = appointmentsData
            .map<Appointment>(
                (appointmentJson) => Appointment.fromJson(appointmentJson))
            .toList();
        return ApiResult.success(appointments);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to load appointments');
      }
    } catch (e) {
      return ApiResult.error(
          'Error loading appointments for billing: ${e.toString()}');
    }
  }

  // Load insurance claims - FIXED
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

      if (response.data['success'] == true) {
        final claimsResponse = InsuranceClaimsResponse.fromJson(response.data);
        state = state.copyWith(
          insuranceClaims: claimsResponse.claims,
          claimsPagination: claimsResponse.pagination,
          isLoadingClaims: false,
        );
      } else {
        state = state.copyWith(
          isLoadingClaims: false,
          error: response.data['error'] ?? 'Failed to load insurance claims',
        );
      }
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoadingClaims: false,
        error: 'Error loading insurance claims: ${e.toString()}',
      );
    }
  }

  // Get bill details - FIXED
  Future<ApiResult<Bill>> getBillDetails(int billId) async {
    try {
      final response = await _apiService.get('/billing/bills/$billId/details');

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to load bill details');
      }
    } catch (e) {
      return ApiResult.error('Error loading bill details: ${e.toString()}');
    }
  }

  // Create manual bill (not linked to appointment) - FIXED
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

      if (response.data['success'] == true) {
        final bill = Bill.fromJson(response.data['bill']);
        // Refresh bills list
        unawaited(loadBills());
        return ApiResult.success(bill);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to create manual bill');
      }
    } catch (e) {
      return ApiResult.error('Error creating manual bill: ${e.toString()}');
    }
  }

  // Update insurance claim status - FIXED
  Future<ApiResult<InsuranceClaim>> updateInsuranceClaim(
      int claimId, Map<String, dynamic> updateData) async {
    try {
      final response = await _apiService.put(
          '/billing/insurance-claims/$claimId', updateData);

      if (response.data['success'] == true) {
        final claim = InsuranceClaim.fromJson(response.data['claim']);
        // Refresh claims list
        unawaited(loadInsuranceClaims());
        return ApiResult.success(claim);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to update insurance claim');
      }
    } catch (e) {
      return ApiResult.error('Error updating insurance claim: ${e.toString()}');
    }
  }

  // Load billing statistics - FIXED
  Future<ApiResult<BillingStats>> loadBillingStats() async {
    try {
      final response = await _apiService.get('/billing/stats');

      if (response.data['success'] == true) {
        final stats = BillingStats.fromJson(response.data['stats']);
        return ApiResult.success(stats);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to load billing stats');
      }
    } catch (e) {
      return ApiResult.error('Error loading billing stats: ${e.toString()}');
    }
  }

  // Treasury methods - FIXED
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

      if (response.data['success'] == true) {
        final dashboard =
            TreasuryDashboard.fromJson(response.data['dashboard']);
        return ApiResult.success(dashboard);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to load treasury dashboard');
      }
    } catch (e) {
      return ApiResult.error(
          'Error loading treasury dashboard: ${e.toString()}');
    }
  }

  // Record expense - FIXED
  Future<ApiResult<TreasuryTransaction>> recordExpense(
      Map<String, dynamic> expenseData) async {
    try {
      final response =
          await _apiService.post('/billing/treasury/expenses', expenseData);

      if (response.data['success'] == true) {
        final expense = TreasuryTransaction.fromJson(response.data['expense']);
        return ApiResult.success(expense);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to record expense');
      }
    } catch (e) {
      return ApiResult.error('Error recording expense: ${e.toString()}');
    }
  }

  // Open cash drawer - FIXED
  Future<ApiResult<CashDrawer>> openCashDrawer(
      double openingBalance, String notes) async {
    try {
      final response = await _apiService.post('/billing/cash-drawer/open', {
        'opening_balance': openingBalance,
        'notes': notes,
      });

      if (response.data['success'] == true) {
        final cashDrawer = CashDrawer.fromJson(response.data['cash_drawer']);
        return ApiResult.success(cashDrawer);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to open cash drawer');
      }
    } catch (e) {
      return ApiResult.error('Error opening cash drawer: ${e.toString()}');
    }
  }

  // Close cash drawer - FIXED
  Future<ApiResult<CashDrawer>> closeCashDrawer(
      double actualCash, String notes) async {
    try {
      final response = await _apiService.post('/billing/cash-drawer/close', {
        'actual_cash': actualCash,
        'notes': notes,
      });

      if (response.data['success'] == true) {
        final cashDrawer = CashDrawer.fromJson(response.data['cash_drawer']);
        return ApiResult.success(cashDrawer);
      } else {
        return ApiResult.error(
            response.data['error'] ?? 'Failed to close cash drawer');
      }
    } catch (e) {
      return ApiResult.error('Error closing cash drawer: ${e.toString()}');
    }
  }

  // Enhanced payment processing with treasury integration - FIXED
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

  // Enhanced refund processing with treasury integration - FIXED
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

  // Clear error state
  void clearError() {
    state = state.copyWith(error: '');
  }

  // Clear all state
  void clear() {
    state = BillingState.initial();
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

final billingStatsProvider =
    FutureProvider<ApiResult<BillingStats>>((ref) async {
  return await ref.read(billingProvider.notifier).loadBillingStats();
});

// New providers for the separated functionality
final appointmentsForBillingProvider =
    FutureProvider.family<ApiResult<List<Appointment>>, Map<String, dynamic>>(
        (ref, filters) async {
  return await ref.read(billingProvider.notifier).getAppointmentsForBilling(
        page: filters['page'] ?? 1,
        dateFrom: filters['date_from'],
        dateTo: filters['date_to'],
      );
});

final generateBillProvider =
    FutureProvider.family<ApiResult<Bill>, int>((ref, appointmentId) async {
  return await ref
      .read(billingProvider.notifier)
      .generateBillFromAppointment(appointmentId);
});

final manualBillProvider =
    FutureProvider.family<ApiResult<Bill>, Map<String, dynamic>>(
        (ref, data) async {
  return await ref.read(billingProvider.notifier).createManualBill(
        patientId: data['patient_id'],
        items: data['items'],
        totalAmount: data['total_amount'],
        discountAmount: data['discount_amount'] ?? 0,
        notes: data['notes'] ?? '',
        dueDays: data['due_days'] ?? 7,
      );
});

final billDetailsProvider =
    FutureProvider.family<ApiResult<Bill>, int>((ref, billId) async {
  return await ref.read(billingProvider.notifier).getBillDetails(billId);
});

// Additional providers for treasury
final treasuryDashboardProvider =
    FutureProvider.family<ApiResult<TreasuryDashboard>, Map<String, dynamic>>(
        (ref, filters) async {
  return await ref.read(billingProvider.notifier).getTreasuryDashboard(
        startDate: filters['start_date'],
        endDate: filters['end_date'],
      );
});

final cashDrawerProvider = FutureProvider<ApiResult<CashDrawer?>>((ref) async {
  final result =
      await ref.read(billingProvider.notifier).getTreasuryDashboard();
  if (result.isSuccess) {
    return ApiResult.success(result.data!.cashDrawer);
  } else {
    return ApiResult.error(result.error);
  }
});
