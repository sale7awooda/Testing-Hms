import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/features/appointments_screen.dart';
import 'package:hospital_management_client/features/billing_screen.dart';
import 'package:hospital_management_client/features/dasboard_screen.dart';
import 'package:hospital_management_client/features/hr_screen.dart';
import 'package:hospital_management_client/features/laboratory_screen.dart';
import 'package:hospital_management_client/features/login_screen.dart';
import 'package:hospital_management_client/features/operations_screen.dart';
import 'package:hospital_management_client/features/patients_screen.dart';
import 'package:hospital_management_client/features/reports_screen.dart';
import 'package:hospital_management_client/features/rooms_screen.dart';
import 'package:hospital_management_client/features/settings_screen.dart';
import 'package:hospital_management_client/shared/widgets/side_menu.dart';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;

    return Scaffold(
      drawer: isMobile ? const SideMenu() : null,
      body: Row(
        children: [
          // Side Menu - Hidden on mobile, shown in drawer
          if (!isMobile) const SideMenu(),
          // Main content area
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}

class AppRoutes {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      // For now, we'll handle auth in the login screen directly
      // You can implement proper auth state management later
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const LoginScreen(),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const DashboardScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/patients',
            name: 'patients',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const PatientsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/appointments',
            name: 'appointments',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const AppointmentsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/rooms',
            name: 'rooms',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const RoomsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/operations',
            name: 'operations',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const OperationsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/laboratory',
            name: 'laboratory',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const LaboratoryScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/billing',
            name: 'billing',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const BillingScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/hr',
            name: 'hr',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const HrScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/reports',
            name: 'reports',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const ReportsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const SettingsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.toString()}'),
      ),
    ),
  );
}