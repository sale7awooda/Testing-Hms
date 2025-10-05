import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hospital_management_client/features/auth/login_screen.dart';
import 'package:hospital_management_client/features/dashboard/dasboard_screen.dart';

// Placeholder screens for other routes - you'll need to create these
class PatientsScreen extends StatelessWidget {
  const PatientsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Patients Screen')));
}

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Appointments Screen')));
}

class LaboratoryScreen extends StatelessWidget {
  const LaboratoryScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Laboratory Screen')));
}

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Billing Screen')));
}

class HrScreen extends StatelessWidget {
  const HrScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('HR Screen')));
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Reports Screen')));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('Settings Screen')));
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
