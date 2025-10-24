import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import '../models/payment_model.dart';
import '../services/api_service.dart';

class PaymentProvider extends StateNotifier<PaymentState> {
  final Ref ref;
  final ApiService _apiService;
  
  CancelToken? _currentRequestToken;

  PaymentProvider(this.ref) 
    : _apiService = ApiService(),
      super(PaymentState.initial());

  Future<void> loadPayments({int page = 1, int? patientId, String paymentMethod = '', String startDate = '', String endDate = ''}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoading: true, error: '');

      final response = await _apiService.get('/payments', params: {
        'page': page,
        'limit': 10,
        'patient_id': patientId,
        'payment_method': paymentMethod,
        'start_date': startDate,
        'end_date': endDate,
      }, cancelToken: _currentRequestToken);

      final paymentsResponse = PaymentsResponse.fromJson(response.data);

      state = state.copyWith(
        payments: paymentsResponse.payments,
        pagination: paymentsResponse.pagination,
        isLoading: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading payments: ${e.toString()}',
      );
    }
  }

  Future<ApiResult<Payment>> processPayment(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/payments', data);
      final payment = Payment.fromJson(response.data['payment']);
      
      unawaited(loadPayments());
      
      return ApiResult.success(payment);
    } catch (e) {
      return ApiResult.error('Error processing payment: ${e.toString()}');
    }
  }

  Future<ApiResult<Receipt>> generateReceipt(int paymentId) async {
    try {
      final response = await _apiService.get('/payments/$paymentId/receipt');
      final receipt = Receipt.fromJson(response.data['receipt']);
      return ApiResult.success(receipt);
    } catch (e) {
      return ApiResult.error('Error generating receipt: ${e.toString()}');
    }
  }

  Future<ApiResult<PaymentStats>> loadPaymentStats() async {
    try {
      final response = await _apiService.get('/payments/stats');
      final stats = PaymentStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading payment stats: ${e.toString()}');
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

class PaymentState {
  final List<Payment> payments;
  final Pagination? pagination;
  final bool isLoading;
  final String error;

  const PaymentState({
    required this.payments,
    this.pagination,
    required this.isLoading,
    required this.error,
  });

  factory PaymentState.initial() => const PaymentState(
    payments: [],
    isLoading: false,
    error: '',
  );

  PaymentState copyWith({
    List<Payment>? payments,
    Pagination? pagination,
    bool? isLoading,
    String? error,
  }) {
    return PaymentState(
      payments: payments ?? this.payments,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final paymentProvider = StateNotifierProvider<PaymentProvider, PaymentState>((ref) {
  return PaymentProvider(ref);
});

final paymentStatsProvider = FutureProvider<PaymentStats>((ref) async {
  final result = await ref.read(paymentProvider.notifier).loadPaymentStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});