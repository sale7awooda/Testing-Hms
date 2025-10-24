import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// User model
class User {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final String? phone;
  final String? email;
  final int? departmentId;
  final String? departmentName;
  final bool isActive;
  final DateTime? lastLogin;

  User({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.phone,
    this.email,
    this.departmentId,
    this.departmentName,
    required this.isActive,
    this.lastLogin,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      fullName: json['full_name'],
      role: json['role'],
      phone: json['phone'],
      email: json['email'],
      departmentId: json['department_id'],
      departmentName: json['department_name'],
      isActive: json['is_active'] == 1,
      lastLogin: json['last_login'] != null ? DateTime.parse(json['last_login']) : null,
    );
  }
}

// User provider
final userProvider = StateNotifierProvider<UserNotifier, User?>((ref) {
  return UserNotifier();
});

class UserNotifier extends StateNotifier<User?> {
  UserNotifier() : super(null);

  void setUser(User user) {
    debugPrint('Setting user in provider: ${user.username}');
    state = user;
  }

  void clearUser() {
    debugPrint('Clearing user from provider');
    state = null;
  }
}
// Provider to access the current route
final currentRouteProvider = Provider<String>((ref) {
  return '/dashboard';
});

// Provider to update the current route
final routerStateProvider = StateNotifierProvider<RouterStateNotifier, String>((ref) {
  return RouterStateNotifier();
});

class RouterStateNotifier extends StateNotifier<String> {
  RouterStateNotifier() : super('/dashboard');

  void setCurrentRoute(String route) {
    state = route;
  }
}

// Helper to get menu index from route
int getMenuIndexFromRoute(String route) {
  switch (route) {
    case '/dashboard':
      return 0;
    case '/patients':
      return 1;
    case '/appointments':
      return 2;
    case '/rooms':
      return 3;
    case '/operations':
      return 4;
    case '/laboratory':
      return 5;
    case '/billing':
      return 6;
    case '/hr':
      return 7;case '/reports':
      return 8;
    case '/settings':
      return 9;
    default:
      return 0;
  }
}

// Permission helper
// Update the Permissions class in providers.dart// Permission helper
// Permission helper
class Permissions {
  static Map<String, Map<String, bool>> getPermissionsForRole(String role) {
    switch (role) {
      case 'admin':
        return {
          'dashboard': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'patients': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'appointments': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'rooms': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'operations': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'laboratory': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'billing': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'hr': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'reports': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'settings': {'view': true, 'create': true, 'edit': true, 'delete': true},
        };
      case 'receptionist':
        return {
          'dashboard': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'patients': {'view': true, 'create': true, 'edit': true, 'delete': false},
          'appointments': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'rooms': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'operations': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'laboratory': {'view': false, 'create': false, 'edit': false, 'delete': false}, // Fixed to false
          'billing': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'hr': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'reports': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'settings': {'view': false, 'create': false, 'edit': false, 'delete': false},
        };
      case 'manager':
        return {
          'dashboard': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'patients': {'view': true, 'create': true, 'edit': true, 'delete': false},
          'appointments': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'rooms': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'operations': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'laboratory': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'billing': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'hr': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'reports': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'settings': {'view': true, 'create': true, 'edit': true, 'delete': true},
        };
      case 'labTech': // Update this line
        return {
          'dashboard': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'patients': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'appointments': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'rooms': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'operations': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'laboratory': {'view': true, 'create': true, 'edit': true, 'delete': false},
          'billing': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'hr': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'reports': {'view': true, 'create': true, 'edit': true, 'delete': false},
          'settings': {'view': false, 'create': false, 'edit': false, 'delete': false},
        };
      case 'accountant':
        return {
          'dashboard': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'patients': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'appointments': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'rooms': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'operations': {'view': false, 'create': false, 'edit': false, 'delete': false},
          'laboratory': {'view': false, 'create': false, 'edit': false, 'delete': false}, // Fixed to false
          'billing': {'view': true, 'create': true, 'edit': true, 'delete': true},
          'hr': {'view': true, 'create': false, 'edit': false, 'delete': false},
          'reports': {'view': true, 'create': true, 'edit': true, 'delete': false},
          'settings': {'view': false, 'create': false, 'edit': false, 'delete': false},
        };
      default:
        return {};
    }
  }
static bool hasAccess(String role, String module, String action) {
    final permissions = getPermissionsForRole(role);
    return permissions[module]?[action] ?? false;
  }
  
}