import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/providers.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/shell/app_shell.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class ExpenseManagerApp extends ConsumerWidget {
  const ExpenseManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return MaterialApp(
      title: 'Expense Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: auth.when(
        data: (User? user) {
          if (user == null) return const WelcomeScreen();
          return const AppShell();
        },
        loading: () => const Scaffold(
          backgroundColor: AppColors.cream,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.teal),
          ),
        ),
        error: (error, _) => const WelcomeScreen(),
      ),
    );
  }
}
