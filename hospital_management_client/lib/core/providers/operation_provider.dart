import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import '../models/operation_model.dart';
import '../services/api_service.dart';

class OperationProvider extends StateNotifier<OperationState> {
  final Ref ref;
  final ApiService _apiService;
  
  CancelToken? _currentRequestToken;

  OperationProvider(this.ref) 
    : _apiService = ApiService(),
      super(OperationState.initial());

  Future<void> loadOperations({int page = 1, String status = '', String date = ''}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoading: true, error: '');

      final response = await _apiService.get('/operations', params: {
        'page': page,
        'limit': 10,
        'status': status,
        'date': date,
      }, cancelToken: _currentRequestToken);

      final operationsResponse = OperationsResponse.fromJson(response.data);

      state = state.copyWith(
        operations: operationsResponse.operations,
        pagination: operationsResponse.pagination,
        isLoading: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading operations: ${e.toString()}',
      );
    }
  }

  Future<ApiResult<Operation>> scheduleOperation(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/operations', data);
      final operation = Operation.fromJson(response.data['operation']);
      
      unawaited(loadOperations());
      
      return ApiResult.success(operation);
    } catch (e) {
      return ApiResult.error('Error scheduling operation: ${e.toString()}');
    }
  }

  Future<ApiResult<Operation>> updateOperationStatus(int operationId, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.put('/operations/$operationId/status', data);
      final operation = Operation.fromJson(response.data['operation']);
      
      unawaited(loadOperations());
      
      return ApiResult.success(operation);
    } catch (e) {
      return ApiResult.error('Error updating operation: ${e.toString()}');
    }
  }

  Future<ApiResult<OperationStats>> loadOperationStats() async {
    try {
      final response = await _apiService.get('/operations/stats');
      final stats = OperationStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading operation stats: ${e.toString()}');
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

class OperationState {
  final List<Operation> operations;
  final Pagination? pagination;
  final bool isLoading;
  final String error;

  const OperationState({
    required this.operations,
    this.pagination,
    required this.isLoading,
    required this.error,
  });

  factory OperationState.initial() => const OperationState(
    operations: [],
    isLoading: false,
    error: '',
  );

  OperationState copyWith({
    List<Operation>? operations,
    Pagination? pagination,
    bool? isLoading,
    String? error,
  }) {
    return OperationState(
      operations: operations ?? this.operations,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final operationProvider = StateNotifierProvider<OperationProvider, OperationState>((ref) {
  return OperationProvider(ref);
});

final operationStatsProvider = FutureProvider<OperationStats>((ref) async {
  final result = await ref.read(operationProvider.notifier).loadOperationStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});