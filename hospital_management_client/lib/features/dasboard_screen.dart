import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/providers/providers.dart';

import '../../app/theme.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    // Watch for locale changes to force rebuild
    // ignore: unused_local_variable
    final currentLocale = ref.watch(localeProvider);
    
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1024;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Padding(
          padding: _getContentPadding(screenSize.width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              _buildHeader(isMobile, isTablet),
              SizedBox(height: _getHeaderSpacing(screenSize.height)),

              // Stats Grid
              _buildStatsGrid(context, isMobile, isTablet),
              SizedBox(height: _getGridSpacing(screenSize.height)),

              // Recent Activity & Quick Actions
              Expanded(
                child: _buildContentRow(isMobile, isTablet, screenSize.width),
              ),
            ],
          ),
        ),
      ),
    );
  }
  // Responsive layout calculations
  EdgeInsets _getContentPadding(double screenWidth) {
    if (screenWidth < 600) {
      return const EdgeInsets.all(16);
    } else if (screenWidth < 1024) {
      return const EdgeInsets.all(24);
    } else {
      return const EdgeInsets.all(32);
    }
  }

  double _getHeaderSpacing(double screenHeight) {
    if (screenHeight < 700) return 16;
    if (screenHeight < 900) return 20;
    return 24;
  }

  double _getGridSpacing(double screenHeight) {
    if (screenHeight < 700) return 20;
    if (screenHeight < 900) return 24;
    return 32;
  }

  Widget _buildHeader(bool isMobile, bool isTablet) {
    return Row(
      children: [
        if (isMobile)
          IconButton(
            icon: Icon(
              Icons.menu,
              color: AppColors.white,
              size: isMobile ? 24 : 28,
            ),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        Expanded(
          child: Text(
            'dashboard'.tr(),
            style: _getTitleStyle(isMobile, isTablet),
          ),
        ),
        // Add user profile/notification icons for larger screens
        if (!isMobile)
          Row(
            children: [
              IconButton(
                icon:
                    Icon(Icons.notifications_outlined, color: AppColors.white),
                onPressed: () {},
              ),
              IconButton(
                icon:
                    Icon(Icons.account_circle_outlined, color: AppColors.white),
                onPressed: () {},
              ),
            ],
          ),
      ],
    );
  }

  TextStyle _getTitleStyle(bool isMobile, bool isTablet) {
    if (isMobile) {
      return AppTextStyles.heading1.copyWith(
        color: AppColors.white,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      );
    } else if (isTablet) {
      return AppTextStyles.headingLarge.copyWith(
        color: AppColors.white,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      );
    } else {
      return AppTextStyles.headingXLarge.copyWith(
        color: AppColors.white,
        fontSize: 32,
        fontWeight: FontWeight.w700,
      );
    }
  }

  Widget _buildStatsGrid(BuildContext context, bool isMobile, bool isTablet) {
    final crossAxisCount = _getCrossAxisCount(context);
    final childAspectRatio = _getChildAspectRatio(context);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio,
      crossAxisSpacing: isMobile ? 12 : 16,
      mainAxisSpacing: isMobile ? 12 : 16,
      padding: EdgeInsets.zero,
      children: [
        _StatCard(
          title: 'total_patients'.tr(),
          value: '1,234',
          icon: Icons.people_alt_outlined,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'today_appointments'.tr(),
          value: '24',
          icon: Icons.calendar_today_outlined,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'pending_tests'.tr(),
          value: '12',
          icon: Icons.science_outlined,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'total_revenue'.tr(),
          value: '\$45,678',
          icon: Icons.attach_money_outlined,
          color: AppColors.secondary,
          gradient: const LinearGradient(
            colors: [Color(0xFFAB47BC), Color(0xFFBA68C8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          isMobile: isMobile,
        ),
        // Additional stat card for larger screens
        if (crossAxisCount > 4)
          _StatCard(
            title: 'available_beds'.tr(),
            value: '48',
            icon: Icons.hotel_outlined,
            color: AppColors.primary,
            gradient: const LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF21CBF3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            isMobile: isMobile,
          ),
      ],
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 400) return 2;
    if (screenWidth < 900) return 3;
    if (screenWidth < 1200) return 4;
    return 5;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 600) return 1.2;
    if (screenWidth < 1024) return 1.4;
    return 1.6;
  }

  Widget _buildContentRow(bool isMobile, bool isTablet, double screenWidth) {
    if (isMobile) {
      return _buildMobileContent();
    } else {
      return _buildDesktopContent(isTablet, screenWidth);
    }
  }

  Widget _buildMobileContent() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Recent Activity Card
          _buildRecentActivityCard(true),
          const SizedBox(height: 16),

          // Quick Actions Card
          _buildQuickActionsCard(true),
        ],
      ),
    );
  }

  Widget _buildDesktopContent(bool isTablet, double screenWidth) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Recent Activity Card
        Expanded(
          flex: isTablet ? 2 : 3,
          child: _buildRecentActivityCard(false),
        ),

        SizedBox(width: isTablet ? 16 : 24),

        // Quick Actions Card
        Expanded(
          flex: isTablet ? 1 : 2,
          child: _buildQuickActionsCard(false),
        ),
      ],
    );
  }

  Widget _buildRecentActivityCard(bool isMobile) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(16) : const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timeline_outlined,
                  color: AppColors.primary,
                  size: isMobile ? 20 : 24,
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Text(
                  'recent_activity'.tr(),
                  style: isMobile
                      ? AppTextStyles.heading3
                          .copyWith(color: AppColors.grey800)
                      : AppTextStyles.heading2
                          .copyWith(color: AppColors.grey800),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _ActivityItem(
                    title: 'New patient registered',
                    subtitle: 'John Doe - 2 hours ago',
                    icon: Icons.person_add_alt_1_outlined,
                    color: AppColors.success,
                    isMobile: isMobile,
                  ),
                  _ActivityItem(
                    title: 'Lab test completed',
                    subtitle: 'Blood Test - 4 hours ago',
                    icon: Icons.science_outlined,
                    color: AppColors.info,
                    isMobile: isMobile,
                  ),
                  _ActivityItem(
                    title: 'Appointment scheduled',
                    subtitle: 'Dr. Smith - 6 hours ago',
                    icon: Icons.calendar_today_outlined,
                    color: AppColors.warning,
                    isMobile: isMobile,
                  ),
                  _ActivityItem(
                    title: 'Payment received',
                    subtitle: 'Invoice #1234 - 8 hours ago',
                    icon: Icons.payment_outlined,
                    color: AppColors.secondary,
                    isMobile: isMobile,
                  ),
                  _ActivityItem(
                    title: 'New employee added',
                    subtitle: 'Nurse Jane - 1 day ago',
                    icon: Icons.person_outline,
                    color: AppColors.primary,
                    isMobile: isMobile,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsCard(bool isMobile) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusXL,
      ),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(16) : const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.flash_on_outlined,
                  color: AppColors.primary,
                  size: isMobile ? 20 : 24,
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Text(
                  'quick_actions'.tr(),
                  style: isMobile
                      ? AppTextStyles.heading3
                          .copyWith(color: AppColors.grey800)
                      : AppTextStyles.heading2
                          .copyWith(color: AppColors.grey800),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),
            Column(
              children: [
                _QuickActionItem(
                  title: 'Add Patient',
                  icon: Icons.person_add_outlined,
                  isMobile: isMobile,
                  onTap: () {
                    // TODO: Navigate to add patient
                  },
                ),
                _QuickActionItem(
                  title: 'Schedule Appointment',
                  icon: Icons.calendar_today_outlined,
                  isMobile: isMobile,
                  onTap: () {
                    // TODO: Navigate to schedule appointment
                  },
                ),
                _QuickActionItem(
                  title: 'Create Lab Test',
                  icon: Icons.science_outlined,
                  isMobile: isMobile,
                  onTap: () {
                    // TODO: Navigate to create lab test
                  },
                ),
                _QuickActionItem(
                  title: 'Generate Report',
                  icon: Icons.analytics_outlined,
                  isMobile: isMobile,
                  onTap: () {
                    // TODO: Navigate to generate report
                  },
                ),
                if (!isMobile)
                  _QuickActionItem(
                    title: 'Manage Staff',
                    icon: Icons.people_outline,
                    isMobile: isMobile,
                    onTap: () {
                      // TODO: Navigate to manage staff
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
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
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: AppBorderRadius.borderRadiusLG,
      ),
      child: Container(width: 150,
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
              // Title
              Text(
                title,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: isMobile ? 12 : 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isMobile ? 8 : 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Icon with background
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: AppBorderRadius.borderRadiusMD,
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: isMobile ? 22 : 26,
                    ),
                  ), // Value
                  Center(
                    child: Text(
                      value,
                      style: (isMobile
                              ? AppTextStyles.heading3
                              : AppTextStyles.heading2)
                          .copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isMobile ? 20 : 24,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isMobile;

  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 10 : 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
          child: Icon(
            icon,
            color: color,
            size: isMobile ? 18 : 20,
          ),
        ),
        title: Text(
          title,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: isMobile ? 14 : 16,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.grey400,
            fontSize: isMobile ? 12 : 14,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: isMobile ? 14 : 16,
          color: AppColors.grey400,
        ),
        contentPadding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        onTap: () {
          // TODO: Handle activity item tap
        },
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isMobile;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.title,
    required this.icon,
    required this.isMobile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 10 : 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: AppBorderRadius.borderRadiusMD,
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: isMobile ? 18 : 20,
          ),
        ),
        title: Text(
          title,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: isMobile ? 14 : 16,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: isMobile ? 14 : 16,
          color: AppColors.grey400,
        ),
        contentPadding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        onTap: onTap,
      ),
    );
  }
}
