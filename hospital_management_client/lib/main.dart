import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';

import 'app/routes.dart';
import 'app/theme.dart'; // Import the theme
import 'core/providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'translations',
      fallbackLocale: const Locale('en'),
      child: ProviderScope(
        child: HospitalManagementApp(),
      ),
    ),
  );
}

class HospitalManagementApp extends ConsumerWidget {
  HospitalManagementApp({super.key});

  final GoRouter _router = AppRoutes.router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    
    return MaterialApp.router(
      routerConfig: _router,
      title: 'Hospital Management System',
      theme: AppTheme.lightTheme, // Use our custom theme
      darkTheme: ThemeData.dark(), // Optional: add dark theme later
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}