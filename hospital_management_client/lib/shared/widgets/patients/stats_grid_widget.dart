import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../../../app/theme.dart';

class StatsGridWidget extends StatelessWidget {
  final Map<String, int> currentStats;
  final bool isLoading;
  final bool isMobile;
  final VoidCallback? onRefreshStats;

  const StatsGridWidget({
    super.key,
    required this.currentStats,
    required this.isLoading,
    required this.isMobile,
    this.onRefreshStats,
  });

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = _getCrossAxisCount(context);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      childAspectRatio: _getChildAspectRatio(context),
      crossAxisSpacing: isMobile ? 12 : 16,
      mainAxisSpacing: isMobile ? 12 : 16,
      children: [
        _StatCard(
          title: 'total_patients'.tr(),
          value: currentStats['total']?.toString() ?? '0',
          icon: Icons.people_outlined,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
          isLoading: isLoading,
          onTap: onRefreshStats,
        ),
        _StatCard(
          title: 'inpatient'.tr(),
          value: currentStats['inpatient']?.toString() ?? '0',
          icon: Icons.hotel_outlined,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
          isLoading: isLoading,
        ),
        _StatCard(
          title: 'outpatient'.tr(),
          value: currentStats['outpatient']?.toString() ?? '0',
          icon: Icons.airline_seat_individual_suite_outlined,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
          isLoading: isLoading,
        ),
        _StatCard(
          title: 'emergency'.tr(),
          value: currentStats['emergency']?.toString() ?? '0',
          icon: Icons.emergency_outlined,
          color: AppColors.error,
          gradient: const LinearGradient(
            colors: [Color(0xFFEF5350), Color(0xFFE57373)],
          ),
          isMobile: isMobile,
          isLoading: isLoading,
        ),
      ],
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 2;
    if (screenWidth < 600) return 2;
    if (screenWidth < 768) return 2;
    if (screenWidth < 1024) return 4;
    if (screenWidth < 1200) return 4;
    return 4;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 1.1;
    if (screenWidth > 480 && screenWidth < 1024) return 1.5;
    return 2.2;
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;
  final bool isMobile;
  final bool isLoading;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.isMobile,
    required this.isLoading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        height: isMobile ? 90 : 110,
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: AppBorderRadius.borderRadiusLG,
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: AppBorderRadius.borderRadiusLG,
            ),
            child: Padding(
              padding:
                  isMobile ? const EdgeInsets.all(5) : const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: isMobile ? 12 : 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isMobile ? 8 : 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: AppBorderRadius.borderRadiusMD,
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: isMobile ? 20 : 24,
                        ),
                      ),
                      isLoading
                          ? LoadingAnimationWidget.threeRotatingDots(
                              color: AppColors.white,
                              size: 25,
                            )
                          : Text(
                              value,
                              style: (isMobile
                                      ? AppTextStyles.heading3
                                      : AppTextStyles.heading2)
                                  .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: isMobile ? 18 : 22,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}