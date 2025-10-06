import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hospital_management_client/core/providers/auth_provider.dart';

import '../../app/theme.dart';
import '../../core/providers/router_provider.dart';

class SideMenu extends ConsumerStatefulWidget {
  const SideMenu({super.key});

  @override
  ConsumerState<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends ConsumerState<SideMenu> {
  final List<MenuSection> _menuSections = [
    MenuSection(
      title: 'main'.tr(),
      items: [
        MenuItem(
          title: 'dashboard'.tr(),
          icon: Icons.dashboard_outlined,
          route: '/dashboard',
          index: 0,
          module: 'dashboard',
        ),
        MenuItem(
          title: 'patients'.tr(),
          icon: Icons.people_outlined,
          route: '/patients',
          index: 1,
          module: 'patients',
        ),
        MenuItem(
          title: 'appointments'.tr(),
          icon: Icons.calendar_today_outlined,
          route: '/appointments',
          index: 2,
          module: 'appointments',
        ),
        MenuItem(
          title: 'rooms'.tr(),
          icon: Icons.local_hotel_outlined,
          route: '/rooms',
          index: 3,
          module: 'rooms',
        ),
        MenuItem(
          title: 'operations'.tr(),
          icon: Icons.health_and_safety_outlined,
          route: '/operations',
          index: 4,
          module: 'operations',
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
          index: 5,
          module: 'laboratory',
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
          index: 6,
          module: 'billing',
        ),
        MenuItem(
          title: 'hr'.tr(),
          icon: Icons.business_center_outlined,
          route: '/hr',
          index: 7,
          module: 'hr',
        ),
        MenuItem(
          title: 'reports'.tr(),
          icon: Icons.analytics_outlined,
          route: '/reports',
          index: 8,
          module: 'reports',
        ),
        MenuItem(
          title: 'settings'.tr(),
          icon: Icons.settings_outlined,
          route: '/settings',
          index: 9,
          module: 'settings',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final currentRoute = ref.watch(routerStateProvider);
    final currentIndex = getMenuIndexFromRoute(currentRoute);
    final user = ref.watch(userProvider);

    // For mobile, we don't show the side menu as a permanent drawer
    if (isMobile) {
      return const SizedBox.shrink();
    }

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
          _buildHeader(isMobile),

          // Menu Sections
          Expanded(
            child: CustomScrollView(
              slivers: [
                for (final section in _menuSections)
                  _buildMenuSection(section, isMobile, currentIndex, user),
              ],
            ),
          ),

          // User Info & Logout
          _buildUserSection(isMobile, user),
        ],
      ),
    );
  }

  // Responsive width calculations
  double _getMenuWidth(double screenWidth) {
    if (screenWidth < 600) return 200;
    if (screenWidth < 1024) return 220;
    if (screenWidth < 1440) return 230;
    return 300;
  }

  Widget _buildHeader(bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 5 : 10, vertical: isMobile ? 15 : 25),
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
          SizedBox(width: isMobile ? 5 : 8),

          // App Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Care Hospital'.tr(),
                  style: (isMobile
                          ? AppTextStyles.heading3
                          : AppTextStyles.heading3)
                      .copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 16 : 18,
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

  Widget _buildMenuSection(
      MenuSection section, bool isMobile, int currentIndex, User? user) {
    // Filter menu items based on user permissions
    final accessibleItems = section.items.where((item) {
      if (user == null) return false;
      return Permissions.hasAccess(user.role, item.module);
    }).toList();

    // Don't show section if no items are accessible
    if (accessibleItems.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          if (section.title.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(
                left: isMobile ? 10 : 15,
                right: isMobile ? 10 : 15,
                top: isMobile ? 10 : 15,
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
            _buildMenuTile(item, isMobile, currentIndex, user),
        ],
      ),
    );
  }

  Widget _buildMenuTile(
      MenuItem item, bool isMobile, int currentIndex, User? user) {
    final isSelected = currentIndex == item.index;
    final hasAccess =
        user != null && Permissions.hasAccess(user.role, item.module);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isMobile ? 5 : 10,
      ),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: AppBorderRadius.borderRadiusMD,
        child: InkWell(
          onTap: hasAccess ? () => _navigateToPage(item) : null,
          borderRadius: AppBorderRadius.borderRadiusMD,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 5 : 10,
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
                        : (hasAccess ? AppColors.grey200 : AppColors.grey100),
                    borderRadius: AppBorderRadius.borderRadiusSM,
                  ),
                  child: Icon(
                    item.icon,
                    color: isSelected
                        ? AppColors.white
                        : (hasAccess ? AppColors.black : AppColors.grey400),
                    size: isMobile ? 18 : 20,
                  ),
                ),
                SizedBox(width: isMobile ? 12 : 16),

                // Title
                Expanded(
                  child: Text(
                    item.title,
                    style: AppTextStyles.body.copyWith(
                      // decoration:hasAccess? TextDecoration.none: TextDecoration.lineThrough,
                      color: isSelected
                          ? AppColors.primary
                          : (hasAccess ? AppColors.black : AppColors.grey400),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: isMobile ? 14 : 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Lock icon for inaccessible items or selected indicator
                if (!hasAccess)
                  Icon(
                    Icons.lock_outline,
                    color: AppColors.error,
                    size: isMobile ? 15 : 20,
                  )
                else if (isSelected)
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

  Widget _buildUserSection(bool isMobile, User? user) {
    if (user == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 15),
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
              // User Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: isMobile ? 14 : 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isMobile ? 2 : 4),
                    Text(
                      _getRoleDisplayName(user.role),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.grey400,
                        fontSize: isMobile ? 11 : 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (user.departmentName != null) ...[
                      SizedBox(height: isMobile ? 2 : 4),
                      Text(
                        user.departmentName!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.grey400,
                          fontSize: isMobile ? 10 : 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              // Avatar with user initial
              Container(
                width: isMobile ? 36 : 40,
                height: isMobile ? 36 : 40,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: AppBorderRadius.borderRadiusLG,
                ),
                child: Center(
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : 'U',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
            ],
          ),

          // Online Status & Last Login + Logout
          SizedBox(height: isMobile ? 8 : 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                      )),
                  // Logout Button
                  IconButton(
                    icon: Icon(
                      Icons.logout_outlined,
                      color: AppColors.error,
                      size: isMobile ? 20 : 25,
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
              if (user.lastLogin != null) ...[
                SizedBox(height: isMobile ? 4 : 6),
                Text(
                  'Last login: ${_formatLastLogin(user.lastLogin!)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey400,
                    fontSize: isMobile ? 9 : 10,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'admin':
        return 'Administrator';
      case 'receptionist':
        return 'Receptionist';
      case 'manager':
        return 'Manager';
      case 'labTech':
        return 'Lab Technician';
      case 'accountant':
        return 'Accountant';
      default:
        return role;
    }
  }

  String _formatLastLogin(DateTime lastLogin) {
    final now = DateTime.now();
    final difference = now.difference(lastLogin);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _navigateToPage(MenuItem item) {
    // Update the router state
    ref.read(routerStateProvider.notifier).setCurrentRoute(item.route);

    // Navigate to the route
    context.go(item.route);
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('logout_confirmation'.tr()),
        content: Text('are_you_sure_logout'.tr()),
        shape: RoundedRectangleBorder(
            borderRadius: AppBorderRadius.borderRadiusXL),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              final auth = ref.read(authProvider);
              auth.logout(ref);
              ref.read(routerStateProvider.notifier).setCurrentRoute('/dashboard');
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
  final String module;

  MenuItem({
    required this.title,
    required this.icon,
    required this.route,
    required this.index,
    required this.module,
  });
}
