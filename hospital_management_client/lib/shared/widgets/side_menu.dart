import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../app/theme.dart';

class SideMenu extends ConsumerStatefulWidget {
  const SideMenu({super.key});

  @override
  ConsumerState<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends ConsumerState<SideMenu> {
  int _selectedIndex = 0;

  final List<MenuSection> _menuSections = [
    MenuSection(
      title: 'main'.tr(),
      items: [
        MenuItem(
          title: 'dashboard'.tr(),
          icon: Icons.dashboard_outlined,
          route: '/dashboard',
          index: 0,
        ),
        MenuItem(
          title: 'patients'.tr(),
          icon: Icons.people_outlined,
          route: '/patients',
          index: 1,
        ),
        MenuItem(
          title: 'appointments'.tr(),
          icon: Icons.calendar_today_outlined,
          route: '/appointments',
          index: 2,
        ),
      ],
    ),
    MenuSection(
      title: 'medical'.tr(),
      items: [
        MenuItem(
          title: 'laboratory'.tr(),
          icon: Icons.science_outlined,
          route: '/laboratory',
          index: 3,
        ),
      ],
    ),
    MenuSection(
      title: 'administration'.tr(),
      items: [
        MenuItem(
          title: 'billing'.tr(),
          icon: Icons.attach_money_outlined,
          route: '/billing',
          index: 4,
        ),
        MenuItem(
          title: 'hr'.tr(),
          icon: Icons.business_center_outlined,
          route: '/hr',
          index: 5,
        ),
        MenuItem(
          title: 'reports'.tr(),
          icon: Icons.analytics_outlined,
          route: '/reports',
          index: 6,
        ),
        MenuItem(
          title: 'settings'.tr(),
          icon: Icons.settings_outlined,
          route: '/settings',
          index: 7,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1024;

    return Container(
      width: _getMenuWidth(screenSize.width),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: AppShadows.medium,
        border: Border(
          right: BorderSide(
            color: AppColors.grey200,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Header
          _buildHeader(isMobile, isTablet),
          
          // Menu Sections
          Expanded(
            child: CustomScrollView(
              slivers: [
                for (final section in _menuSections)
                  _buildMenuSection(section, isMobile, isTablet),
              ],
            ),
          ),
          
          // User Info & Logout
          _buildUserSection(isMobile, isTablet),
        ],
      ),
    );
  }

  // Responsive width calculations
  double _getMenuWidth(double screenWidth) {
    if (screenWidth < 600) return 280; // Mobile drawer
    if (screenWidth < 1024) return 260; // Tablet
    if (screenWidth < 1440) return 280; // Small desktop
    return 300; // Large desktop
  }

  Widget _buildHeader(bool isMobile, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        boxShadow: AppShadows.small,
      ),
      child: Row(
        children: [
          // Logo/Icon
          Container(
            padding: EdgeInsets.all(isMobile ? 10 : 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.2),
              borderRadius: AppBorderRadius.borderRadiusLG,
            ),
            child: Icon(
              Icons.medical_services_outlined,
              color: AppColors.white,
              size: isMobile ? 24 : 28,
            ),
          ),
          SizedBox(width: isMobile ? 12 : 16),
          
          // App Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Care Hospital'.tr(),
                  style: (isMobile ? AppTextStyles.heading3 : AppTextStyles.heading3).copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 16 : 18,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: isMobile ? 2 : 4),
                Text(
                  'management system'.tr(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: isMobile ? 10 : 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(MenuSection section, bool isMobile, bool isTablet) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          if (section.title.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(
                left: isMobile ? 16 : 20,
                right: isMobile ? 16 : 20,
                top: isMobile ? 16 : 20,
                bottom: isMobile ? 8 : 12,
              ),
              child: Text(
                section.title.toUpperCase(),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.grey400,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  fontSize: isMobile ? 10 : 11,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 4 : 8),
          ],
          
          // Menu Items
          for (final item in section.items)
            _buildMenuTile(item, isMobile, isTablet),
        ],
      ),
    );
  }

  Widget _buildMenuTile(MenuItem item, bool isMobile, bool isTablet) {
    final isSelected = _selectedIndex == item.index;
    
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: isMobile ? 2 : 4,
      ),
      child: Material(
        color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: AppBorderRadius.borderRadiusMD,
        child: InkWell(
          onTap: () => _navigateToPage(item),
          borderRadius: AppBorderRadius.borderRadiusMD,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 16,
              vertical: isMobile ? 10 : 12,
            ),
            child: Row(
              children: [
                // Icon
                Container(
                  padding: EdgeInsets.all(isMobile ? 6 : 8),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? AppColors.primary 
                        : AppColors.grey200,
                    borderRadius: AppBorderRadius.borderRadiusSM,
                  ),
                  child: Icon(
                    item.icon,
                    color: isSelected ? AppColors.white : AppColors.grey600,
                    size: isMobile ? 18 : 20,
                  ),
                ),
                SizedBox(width: isMobile ? 12 : 16),
                
                // Title
                Expanded(
                  child: Text(
                    item.title,
                    style: AppTextStyles.body.copyWith(
                      color: isSelected ? AppColors.primary : AppColors.grey600,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: isMobile ? 14 : 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                
                // Selected Indicator
                if (isSelected)
                  Container(
                    width: 4,
                    height: isMobile ? 20 : 24,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppBorderRadius.borderRadiusSM,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserSection(bool isMobile, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AppColors.grey200,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // User Info
          Row(
            children: [
              // Avatar
              Container(
                width: isMobile ? 36 : 40,
                height: isMobile ? 36 : 40,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: AppBorderRadius.borderRadiusLG,
                ),
                child: Center(
                  child: Text(
                    'A',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(width: isMobile ? 12 : 16),
              
              // User Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin User',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: isMobile ? 14 : 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isMobile ? 2 : 4),
                    Text(
                      'Administrator',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.grey400,
                        fontSize: isMobile ? 11 : 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              
              // Logout Button
              IconButton(
                icon: Icon(
                  Icons.logout_outlined,
                  color: AppColors.grey400,
                  size: isMobile ? 18 : 20,
                ),
                onPressed: _logout,
                tooltip: 'logout'.tr(),
                padding: EdgeInsets.all(isMobile ? 6 : 8),
                constraints: BoxConstraints(
                  minWidth: isMobile ? 36 : 40,
                  minHeight: isMobile ? 36 : 40,
                ),
              ),
            ],
          ),
          
          // Online Status
          SizedBox(height: isMobile ? 8 : 12),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 12,
              vertical: isMobile ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: AppBorderRadius.borderRadiusSM,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: isMobile ? 6 : 8),
                Text(
                  'online'.tr(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w500,
                    fontSize: isMobile ? 10 : 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToPage(MenuItem item) {
    setState(() {
      _selectedIndex = item.index;
    });
    
    // Use pushReplacement to maintain navigation stack like dashboard
    context.pushReplacement(item.route);
    
    // Close drawer if on mobile
    if (Scaffold.of(context).isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('logout_confirmation'.tr()),
        content: Text('are_you_sure_logout'.tr()),
        shape: RoundedRectangleBorder(),//AppBorderRadius.borderRadiusXL,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement proper logout logic
              // Clear auth tokens, etc.
              context.go('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            child: Text('logout'.tr()),
          ),
        ],
      ),
    );
  }
}

class MenuSection {
  final String title;
  final List<MenuItem> items;

  MenuSection({
    required this.title,
    required this.items,
  });
}

class MenuItem {
  final String title;
  final IconData icon;
  final String route;
  final int index;

  MenuItem({
    required this.title,
    required this.icon,
    required this.route,
    required this.index,
  });
}