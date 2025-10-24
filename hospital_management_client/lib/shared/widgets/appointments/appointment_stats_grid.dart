// lib/features/appointments/presentation/widgets/appointment_stats_grid.dart - REFACTORED
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/models/appointment_model.dart';

class AppointmentStatsGrid extends StatelessWidget {
  final AppointmentStats stats;
  final bool isMobile;

  const AppointmentStatsGrid({
    super.key,
    required this.stats,
    required this.isMobile,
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
          title: 'total'.tr(),
          value: stats.total.toString(),
          icon: Icons.calendar_today,
          color: AppColors.primary,
          gradient: AppColors.primaryGradient,
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'pending_payment'.tr(),
          value: stats.pendingPayment.toString(),
          icon: Icons.payment,
          color: Colors.orange,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'confirmed'.tr(),
          value: stats.confirmed.toString(),
          icon: Icons.verified,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'scheduled'.tr(),
          value: stats.confirmed.toString(),
          icon: Icons.schedule,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'completed'.tr(),
          value: stats.completed.toString(),
          icon: Icons.check_circle,
          color: Colors.purple,
          gradient: const LinearGradient(
            colors: [Color(0xFF9C27B0), Color(0xFFBA68C8)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: "today's".tr(),
          value: stats.today.toString(),
          icon: Icons.today,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        if (stats.total > 0) ...[
          _StatCard(
            title: 'revenue'.tr(),
            value: '${stats.total} SDG',
            icon: Icons.attach_money,
            color: Colors.green,
            gradient: const LinearGradient(
              colors: [Color(0xFF388E3C), Color(0xFF4CAF50)],
            ),
            isMobile: isMobile,
          ),
        ],
      ],
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 2;
    if (screenWidth < 768) return 3;
    if (screenWidth < 1024) return 4;
    return 4;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 480) return 1.1;
    if (screenWidth < 768) return 1.3;
    return 1.8;
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;
  final bool isMobile;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isMobile ? 90 : 110,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: AppBorderRadius.borderRadiusLG,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppBorderRadius.borderRadiusMD,
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    style: (isMobile ? AppTextStyles.heading3 : AppTextStyles.heading2).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}