import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/core/models/patients_model.dart';
import 'package:hospital_management_client/core/providers/patients_provider.dart';
import '../models/nurse_model.dart';
import '../services/api_service.dart';

class NurseProvider extends StateNotifier<NurseState> {
  final Ref ref;
  final ApiService _apiService;
  
  CancelToken? _currentRequestToken;

  NurseProvider(this.ref) 
    : _apiService = ApiService(),
      super(NurseState.initial());

  Future<void> loadNurses({int page = 1, String department = '', String shift = '', String status = ''}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoading: true, error: '');

      final response = await _apiService.get('/nurses', params: {
        'page': page,
        'limit': 10,
        'department': department,
        'shift': shift,
        'status': status,
      }, cancelToken: _currentRequestToken);

      final nursesResponse = NursesResponse.fromJson(response.data);

      state = state.copyWith(
        nurses: nursesResponse.nurses,
        pagination: nursesResponse.pagination,
        isLoading: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading nurses: ${e.toString()}',
      );
    }
  }

  Future<void> loadNurseAssignments({int page = 1, int? nurseId, String status = ''}) async {
    try {
      _cancelPendingRequests();
      
      state = state.copyWith(isLoadingAssignments: true, error: '');

      final response = await _apiService.get('/nurses/assignments', params: {
        'page': page,
        'limit': 10,
        'nurse_id': nurseId,
        'status': status,
      }, cancelToken: _currentRequestToken);

      final assignmentsResponse = NurseAssignmentsResponse.fromJson(response.data);

      state = state.copyWith(
        assignments: assignmentsResponse.assignments,
        assignmentsPagination: assignmentsResponse.pagination,
        isLoadingAssignments: false,
      );
    } catch (e) {
      if (_isRequestCancelled(e)) return;
      state = state.copyWith(
        isLoadingAssignments: false,
        error: 'Error loading nurse assignments: ${e.toString()}',
      );
    }
  }

  Future<ApiResult<Nurse>> createNurse(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/nurses', data);
      final nurse = Nurse.fromJson(response.data['nurse']);
      
      unawaited(loadNurses());
      
      return ApiResult.success(nurse);
    } catch (e) {
      return ApiResult.error('Error creating nurse: ${e.toString()}');
    }
  }

  Future<ApiResult<NurseAssignment>> assignNurse(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/nurses/assignments', data);
      final assignment = NurseAssignment.fromJson(response.data['assignment']);
      
      unawaited(loadNurseAssignments());
      
      return ApiResult.success(assignment);
    } catch (e) {
      return ApiResult.error('Error assigning nurse: ${e.toString()}');
    }
  }

  Future<ApiResult<NurseStats>> loadNurseStats() async {
    try {
      final response = await _apiService.get('/nurses/stats');
      final stats = NurseStats.fromJson(response.data);
      return ApiResult.success(stats);
    } catch (e) {
      return ApiResult.error('Error loading nurse stats: ${e.toString()}');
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

class NurseState {
  final List<Nurse> nurses;
  final List<NurseAssignment> assignments;
  final Pagination? pagination;
  final Pagination? assignmentsPagination;
  final bool isLoading;
  final bool isLoadingAssignments;
  final String error;

  const NurseState({
    required this.nurses,
    required this.assignments,
    this.pagination,
    this.assignmentsPagination,
    required this.isLoading,
    required this.isLoadingAssignments,
    required this.error,
  });

  factory NurseState.initial() => const NurseState(
    nurses: [],
    assignments: [],
    isLoading: false,
    isLoadingAssignments: false,
    error: '',
  );

  NurseState copyWith({
    List<Nurse>? nurses,
    List<NurseAssignment>? assignments,
    Pagination? pagination,
    Pagination? assignmentsPagination,
    bool? isLoading,
    bool? isLoadingAssignments,
    String? error,
  }) {
    return NurseState(
      nurses: nurses ?? this.nurses,
      assignments: assignments ?? this.assignments,
      pagination: pagination ?? this.pagination,
      assignmentsPagination: assignmentsPagination ?? this.assignmentsPagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingAssignments: isLoadingAssignments ?? this.isLoadingAssignments,
      error: error ?? this.error,
    );
  }
}

final nurseProvider = StateNotifierProvider<NurseProvider, NurseState>((ref) {
  return NurseProvider(ref);
});

final nurseStatsProvider = FutureProvider<NurseStats>((ref) async {
  final result = await ref.read(nurseProvider.notifier).loadNurseStats();
  if (result.isSuccess) {
    return result.data!;
  } else {
    throw Exception(result.error);
  }
});