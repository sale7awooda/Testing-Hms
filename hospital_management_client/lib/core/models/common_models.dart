// lib/core/models/common_models.dart - ADD MISSING MODELS
import 'package:flutter/material.dart';

@immutable
class Pagination {
  final int page;
  final int limit;
  final int total;
  final int pages;

  const Pagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 10,
      total: json['total'] ?? 0,
      pages: json['pages'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'limit': limit,
      'total': total,
      'pages': pages,
    };
  }

  bool get hasNext => page < pages;
  bool get hasPrev => page > 1;

  Pagination copyWith({
    int? page,
    int? limit,
    int? total,
    int? pages,
  }) {
    return Pagination(
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      pages: pages ?? this.pages,
    );
  }
}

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

  void fold(Function(T data) onSuccess, Function(String error) onError) {
    if (isSuccess) {
      onSuccess(data as T);
    } else {
      onError(error);
    }
  }
}