import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../app/theme.dart';
import '../../shared/widgets/side_menu.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1024;

    return Scaffold(
      drawer: isMobile ? const SideMenu() : null,
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Padding(
          padding: _getContentPadding(screenSize.width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isMobile, isTablet),
              SizedBox(height: _getHeaderSpacing(screenSize.height)),
              _buildStatsGrid(context, isMobile, isTablet),
              SizedBox(height: _getGridSpacing(screenSize.height)),
              Expanded(
                child: _buildContent(context, isMobile, isTablet),
              ),
            ],
          ),
        ),
      ),
    );
  }

  EdgeInsets _getContentPadding(double screenWidth) {
    if (screenWidth < 600) return const EdgeInsets.all(16);
    if (screenWidth < 1024) return const EdgeInsets.all(24);
    return const EdgeInsets.all(32);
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
            icon: Icon(Icons.menu,
                color: AppColors.white, size: isMobile ? 24 : 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        Expanded(
          child: Text(
            'reports'.tr(),
            style: _getTitleStyle(isMobile, isTablet),
          ),
        ),
        if (!isMobile)
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.analytics_outlined, color: AppColors.white),
                onPressed: () {},
              ),
              IconButton(
                icon: Icon(Icons.download_outlined, color: AppColors.white),
                onPressed: () {},
              ),
            ],
          ),
      ],
    );
  }

  TextStyle _getTitleStyle(bool isMobile, bool isTablet) {
    if (isMobile) {
      return AppTextStyles.headingMedium.copyWith(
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

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      childAspectRatio: _getChildAspectRatio(context),
      crossAxisSpacing: isMobile ? 12 : 16,
      mainAxisSpacing: isMobile ? 12 : 16,
      children: [
        _StatCard(
          title: 'monthly_reports'.tr(),
          value: '24',
          icon: Icons.bar_chart_outlined,
          color: AppColors.info,
          gradient: const LinearGradient(
            colors: [Color(0xFF4294F7), Color(0xFF42A5F5)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'financial'.tr(),
          value: '12',
          icon: Icons.pie_chart_outline_outlined,
          color: AppColors.success,
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'medical'.tr(),
          value: '18',
          icon: Icons.medical_services_outlined,
          color: AppColors.warning,
          gradient: const LinearGradient(
            colors: [Color(0xFFFFA726), Color(0xFFFFB74D)],
          ),
          isMobile: isMobile,
        ),
        _StatCard(
          title: 'staff'.tr(),
          value: '8',
          icon: Icons.people_outline,
          color: AppColors.secondary,
          gradient: const LinearGradient(
            colors: [Color(0xFFAB47BC), Color(0xFFBA68C8)],
          ),
          isMobile: isMobile,
        ),
      ],
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 600) return 2;
    if (screenWidth < 1024) return 2;
    return 4;
  }

  double _getChildAspectRatio(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 600) return 1.2;
    if (screenWidth < 1024) return 1.4;
    return 1.6;
  }

  Widget _buildContent(BuildContext context, bool isMobile, bool isTablet) {
    return Card(
      elevation: isMobile ? 4 : 8,
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusXL),
      child: Padding(
        padding: isMobile ? const EdgeInsets.all(16) : const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics_outlined,
                    color: AppColors.primary, size: isMobile ? 20 : 24),
                SizedBox(width: isMobile ? 8 : 12),
                Text('reports_analytics'.tr(),
                    style: _getContentTitleStyle(isMobile)),
                const Spacer(),
                if (!isMobile)
                  ElevatedButton.icon(
                    onPressed: () {},
                    icon: Icon(Icons.add_chart_outlined,
                        size: isMobile ? 16 : 20),
                    label: Text('generate'.tr()),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.analytics_outlined,
                        size: 64, color: AppColors.grey400),
                    SizedBox(height: 16),
                    Text(
                      'Reports & Analytics Dashboard',
                      style: AppTextStyles.heading3
                          .copyWith(color: AppColors.grey600),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Generate comprehensive hospital reports and analytics',
                      style:
                          AppTextStyles.body.copyWith(color: AppColors.grey400),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24),
                    if (isMobile)
                      ElevatedButton.icon(
                        onPressed: () {},
                        icon: Icon(Icons.add_chart_outlined, size: 16),
                        label: Text('generate'.tr()),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _getContentTitleStyle(bool isMobile) {
    return isMobile
        ? AppTextStyles.heading4.copyWith(color: AppColors.grey800)
        : AppTextStyles.heading3.copyWith(color: AppColors.grey800);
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
      shape:
          RoundedRectangleBorder(borderRadius: AppBorderRadius.borderRadiusLG),
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: AppBorderRadius.borderRadiusLG,
        ),
        child: Padding(
          padding:
              isMobile ? const EdgeInsets.all(10) : const EdgeInsets.all(15),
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
