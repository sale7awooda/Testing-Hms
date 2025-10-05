import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../app/theme.dart'; // Import our theme system
import '../../../shared/widgets/side_menu.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final isMobile = AppLayout.isMobile(context);
    // final isTablet = AppLayout.isTablet(context);

    return Scaffold(
      body: Row(
        children: [
          // Side Menu
          if (!isMobile) const SideMenu(), // Hide side menu on mobile

          // Main Content
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
              ),
              child: Padding(
                padding: AppSpacing.paddingLG,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with Mobile Menu Button
                    Row(
                      children: [
                        if (isMobile)
                          IconButton(
                            icon:
                                const Icon(Icons.menu, color: AppColors.white),
                            onPressed: () {
                              // TODO: Implement mobile drawer
                              Scaffold.of(context).openDrawer();
                            },
                          ),
                        Text(
                          'dashboard'.tr(),
                          style: AppLayout.responsiveHeading1(context).copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Stats Grid
                    GridView.count(
                      shrinkWrap: true,
                      crossAxisCount: _getCrossAxisCount(context),
                      crossAxisSpacing: AppSpacing.lg,
                      mainAxisSpacing: AppSpacing.lg,
                      children: [
                        _StatCard(
                          title: 'total_patients'.tr(),
                          value: '1,234',
                          icon: Icons.people_alt_outlined,
                          color: AppColors.info,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
                          ),
                        ),
                        _StatCard(
                          title: 'today_appointments'.tr(),
                          value: '24',
                          icon: Icons.calendar_today_outlined,
                          color: AppColors.success,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
                          ),
                        ),
                        _StatCard(
                          title: 'pending_lab_tests'.tr(),
                          value: '12',
                          icon: Icons.science_outlined,
                          color: AppColors.warning,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
                          ),
                        ),
                        _StatCard(
                          title: 'monthly_revenue'.tr(),
                          value: '\$45,678',
                          icon: Icons.attach_money_outlined,
                          color: AppColors.secondary,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFAB47BC), Color(0xFFBA68C8)],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSpacing.xl),

                    // Recent Activity Section
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Recent Activity Card
                          Expanded(
                            flex: isMobile ? 1 : 2,
                            child: Card(
                              elevation: 8,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppBorderRadius.borderRadiusXL,
                              ),
                              child: Padding(
                                padding: AppSpacing.paddingLG,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.timeline_outlined,
                                          color: AppColors.primary,
                                          size: 24,
                                        ),
                                        SizedBox(width: AppSpacing.sm),
                                        Text(
                                          'recent_activity'.tr(),
                                          style:
                                              AppTextStyles.heading3.copyWith(
                                            color: AppColors.grey800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: AppSpacing.lg),
                                    Expanded(
                                      child: ListView(
                                        children: [
                                          _ActivityItem(
                                            title: 'New patient registered',
                                            subtitle: 'John Doe - 2 hours ago',
                                            icon:
                                                Icons.person_add_alt_1_outlined,
                                            color: AppColors.success,
                                          ),
                                          _ActivityItem(
                                            title: 'Lab test completed',
                                            subtitle:
                                                'Blood Test - 4 hours ago',
                                            icon: Icons.science_outlined,
                                            color: AppColors.info,
                                          ),
                                          _ActivityItem(
                                            title: 'Appointment scheduled',
                                            subtitle: 'Dr. Smith - 6 hours ago',
                                            icon: Icons.calendar_today_outlined,
                                            color: AppColors.warning,
                                          ),
                                          _ActivityItem(
                                            title: 'Payment received',
                                            subtitle:
                                                'Invoice #1234 - 8 hours ago',
                                            icon: Icons.payment_outlined,
                                            color: AppColors.secondary,
                                          ),
                                          _ActivityItem(
                                            title: 'New employee added',
                                            subtitle: 'Nurse Jane - 1 day ago',
                                            icon: Icons.person_outline,
                                            color: AppColors.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Quick Actions Card (Hidden on mobile)
                          if (!isMobile) SizedBox(width: AppSpacing.lg),
                          if (!isMobile)
                            Expanded(
                              flex: 1,
                              child: Card(
                                elevation: 8,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppBorderRadius.borderRadiusXL,
                                ),
                                child: Padding(
                                  padding: AppSpacing.paddingLG,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.flash_on_outlined,
                                            color: AppColors.primary,
                                            size: 24,
                                          ),
                                          SizedBox(width: AppSpacing.sm),
                                          Text(
                                            'quick_actions'.tr(),
                                            style:
                                                AppTextStyles.heading3.copyWith(
                                              color: AppColors.grey800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: AppSpacing.lg),
                                      Column(
                                        children: [
                                          _QuickActionItem(
                                            title: 'Add Patient',
                                            icon: Icons.person_add_outlined,
                                            onTap: () {
                                              // TODO: Navigate to add patient
                                            },
                                          ),
                                          _QuickActionItem(
                                            title: 'Schedule Appointment',
                                            icon: Icons.calendar_today_outlined,
                                            onTap: () {
                                              // TODO: Navigate to schedule appointment
                                            },
                                          ),
                                          _QuickActionItem(
                                            title: 'Create Lab Test',
                                            icon: Icons.science_outlined,
                                            onTap: () {
                                              // TODO: Navigate to create lab test
                                            },
                                          ),
                                          _QuickActionItem(
                                            title: 'Generate Report',
                                            icon: Icons.analytics_outlined,
                                            onTap: () {
                                              // TODO: Navigate to generate report
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    if (AppLayout.isMobile(context)) return 1;
    if (AppLayout.isTablet(context)) return 2;
    return 4;
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: AppBorderRadius.borderRadiusLG,
        ),
        child: Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: AppBorderRadius.borderRadiusLG,
            ),
            child: Padding(
                padding: AppSpacing.paddingLG,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon with background
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: AppBorderRadius.borderRadiusMD,
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      SizedBox(height: AppSpacing.md),
                      // Value
                      Text(
                        value,
                        style: AppTextStyles.heading2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      // Title
                      Text(title,
                          style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.9)))
                    ]))));
  }
}

class _ActivityItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
            leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: AppBorderRadius.borderRadiusMD,
                ),
                child: Icon(icon, color: color, size: 20)),
            title: Text(title,
                style:
                    AppTextStyles.body.copyWith(fontWeight: FontWeight.w500)),
            subtitle: Text(
              subtitle,
              style: AppTextStyles.caption.copyWith(color: AppColors.grey500),
            ),
            trailing: Icon(Icons.arrow_forward_ios,
                size: 16, color: AppColors.grey500),
            contentPadding: EdgeInsets.zero,
            onTap: () {
              // TODO: Handle activity item tap
            }));
  }
}

class _QuickActionItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha:0.1),
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: AppColors.grey500,
        ),
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
      ),
    );
  }
}
