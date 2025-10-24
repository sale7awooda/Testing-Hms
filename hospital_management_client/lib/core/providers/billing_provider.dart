import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import '../models/billing_model.dart';
import '../services/api_service.dart';

class BillingProvider extends StateNotifier<BillingState> {
  final Ref ref;
  final ApiService _apiService;
  
  CancelToken? _currentRequestToken;

  BillingProvider(this.ref) 
    : _apiService = ApiService(),
      super(BillingState.initial());

  Future<void> loadBills({int page = 1, String status = '', int? patientId}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoading: true, error: '');

      final response = await _apiService.get('/bills', params: {
        'page': page,
        'limit': 10,
        'status': status,
        'patient_id': patientId,
      }, cancelToken: _currentRequestToken);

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

  Future<ApiResult<Bill>> createBill(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/bills', data);
      final bill = Bill.fromJson(response.data['bill']);
      
      unawaited(loadBills());
      
      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error creating bill: ${e.toString()}');
    }
  }

  Future<ApiResult<Bill>> getBillDetails(int billId) async {
    try {
      final response = await _apiService.get('/bills/$billId/details');
      final bill = Bill.fromJson(response.data['bill']);
      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error loading bill details: ${e.toString()}');
    }
  }

  Future<ApiResult<Bill>> updateBillStatus(int billId, String status) async {
    try {
      final response = await _apiService.put('/bills/$billId/status', {
        'status': status
      });
      final bill = Bill.fromJson(response.data['bill']);
      
      unawaited(loadBills());
      
      return ApiResult.success(bill);
    } catch (e) {
      return ApiResult.error('Error updating bill status: ${e.toString()}');
    }
  }

  Future<ApiResult<BillingStats>> loadBillingStats() async {
    try {
      final response = await _apiService.get('/bills/stats');
      final stats = BillingStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading billing stats: ${e.toString()}');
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
  final Pagination? pagination;
  final bool isLoading;
  final String error;

  const BillingState({
    required this.bills,
    this.pagination,
    required this.isLoading,
    required this.error,
  });

  factory BillingState.initial() => const BillingState(
    bills: [],
    isLoading: false,
    error: '',
  );

  BillingState copyWith({
    List<Bill>? bills,
    Pagination? pagination,
    bool? isLoading,
    String? error,
  }) {
    return BillingState(
      bills: bills ?? this.bills,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final billingProvider = StateNotifierProvider<BillingProvider, BillingState>((ref) {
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