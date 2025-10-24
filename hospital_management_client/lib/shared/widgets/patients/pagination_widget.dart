import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../app/theme.dart';
import '../../../core/models/patients_model.dart';

class PaginationWidget extends StatelessWidget {
  final Pagination pagination;
  final bool isMobile;
  final Function(int) onPageChanged;

  const PaginationWidget({
    super.key,
    required this.pagination,
    required this.isMobile,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.grey200)),
        color: AppColors.grey100,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (pagination.page > 1)
            IconButton(
              icon: const Icon(Icons.first_page),
              onPressed: () => onPageChanged(1),
              tooltip: 'first_page'.tr(),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: pagination.page > 1
                ? () => onPageChanged(pagination.page - 1)
                : null,
            tooltip: 'previous_page'.tr(),
          ),
          if (!isMobile) ..._buildPageNumbers(pagination, isMobile),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: pagination.page < pagination.pages
                ? () => onPageChanged(pagination.page + 1)
                : null,
            tooltip: 'next_page'.tr(),
          ),
          if (pagination.page < pagination.pages)
            IconButton(
              icon: const Icon(Icons.last_page),
              onPressed: () => onPageChanged(pagination.pages),
              tooltip: 'last_page'.tr(),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildPageNumbers(Pagination pagination, bool isMobile) {
    final List<int> pageNumbers = [];
    final int maxVisiblePages = isMobile ? 3 : 5;
    int start = pagination.page - (maxVisiblePages ~/ 2);
    int end = pagination.page + (maxVisiblePages ~/ 2);

    if (start < 1) {
      end += 1 - start;
      start = 1;
    }
    if (end > pagination.pages) {
      start -= end - pagination.pages;
      end = pagination.pages;
    }
    if (start < 1) start = 1;

    for (int i = start; i <= end; i++) {
      pageNumbers.add(i);
    }

    return pageNumbers.map((page) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        child: InkWell(
          onTap: () => onPageChanged(page),
          borderRadius: AppBorderRadius.borderRadiusSM,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: page == pagination.page
                  ? AppColors.primary
                  : Colors.transparent,
              borderRadius: AppBorderRadius.borderRadiusSM,
              border: Border.all(
                color: page == pagination.page
                    ? AppColors.primary
                    : AppColors.grey400,
              ),
            ),
            child: Text(
              page.toString(),
              style: AppTextStyles.bodySmall.copyWith(
                color: page == pagination.page
                    ? AppColors.white
                    : AppColors.grey800,
                fontWeight: page == pagination.page
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      );
    }).toList();
  }
}