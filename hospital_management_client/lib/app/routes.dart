import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hospital_management_client/features/appointments_screen.dart';
import 'package:hospital_management_client/features/billing_screen.dart';
import 'package:hospital_management_client/features/hr_screen.dart';
import 'package:hospital_management_client/features/laboratory_screen.dart';
import 'package:hospital_management_client/features/login_screen.dart';
import 'package:hospital_management_client/features/dasboard_screen.dart';
import 'package:hospital_management_client/features/patients_screen.dart';
import 'package:hospital_management_client/features/reports_screen.dart';
import 'package:hospital_management_client/features/settings_screen.dart';

// Placeholder screens for other routes - you'll need to create these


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
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const DashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/patients',
        name: 'patients',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const PatientsScreen(),
        ),
      ),
      GoRoute(
        path: '/appointments',
        name: 'appointments',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const AppointmentsScreen(),
        ),
      ),
      GoRoute(
        path: '/laboratory',
        name: 'laboratory',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const LaboratoryScreen(),
        ),
      ),
      GoRoute(
        path: '/billing',
        name: 'billing',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const BillingScreen(),
        ),
      ),
      GoRoute(
        path: '/hr',
        name: 'hr',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const HrScreen(),
        ),
      ),
      GoRoute(
        path: '/reports',
        name: 'reports',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const ReportsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const SettingsScreen(),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.toString()}'),
      ),
    ),
  );
}
