import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'route_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/household/presentation/screens/household_setup_screen.dart';
import '../../features/expenses/presentation/screens/expense_detail_screen.dart';
import '../../features/expenses/presentation/screens/home_screen.dart';
import '../../features/expenses/presentation/screens/new_expense_screen.dart';
import '../../features/chores/presentation/screens/chores_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: RouteConstants.splash,
    redirect: (context, state) {
      final isLoggingIn = state.matchedLocation == RouteConstants.login;
      final isSplash = state.matchedLocation == RouteConstants.splash;
      final isVerifyEmail = state.matchedLocation == RouteConstants.verifyEmail;
      final isHouseholdSetup =
          state.matchedLocation == RouteConstants.householdSetup;

      // Tunggu hingga status autentikasi selesai dimuat dari Firebase Auth
      if (authState.isLoading) {
        return isSplash ? null : RouteConstants.splash;
      }

      final user = authState.asData?.value;

      if (user == null) {
        // Belum login -> arahkan ke halaman Login
        return isLoggingIn ? null : RouteConstants.login;
      }

      // DEC-022 (OPN-002 Opsi A): wajib verifikasi email sebelum masuk Setup Rumah
      if (!user.emailVerified) {
        return isVerifyEmail ? null : RouteConstants.verifyEmail;
      }

      // Pengguna sudah login & terverifikasi
      if (!user.hasHousehold) {
        // Pengguna belum memiliki rumah / status masih unknown -> wajib ke Setup Rumah
        // Pengguna tidak diizinkan mengakses Beranda atau fitur rumah sebelum memiliki rumah
        return isHouseholdSetup ? null : RouteConstants.householdSetup;
      }

      // Pengguna sudah memiliki rumah
      if (isLoggingIn || isSplash || isHouseholdSetup || isVerifyEmail) {
        return RouteConstants.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RouteConstants.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteConstants.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteConstants.verifyEmail,
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: RouteConstants.householdSetup,
        builder: (context, state) => const HouseholdSetupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            floatingActionButton: Semantics(
              button: true,
              label: 'Catat Pengeluaran',
              child: SizedBox(
                width: 56,
                height: 56,
                child: FloatingActionButton(
                  onPressed: () {
                    context.push(RouteConstants.newExpense);
                  },
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  tooltip: 'Catat Pengeluaran',
                  elevation: 2,
                  child: const Icon(Icons.add, size: 26),
                ),
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Beranda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.cleaning_services_outlined),
                  selectedIcon: Icon(Icons.cleaning_services),
                  label: 'Piket',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assessment_outlined),
                  selectedIcon: Icon(Icons.assessment),
                  label: 'Laporan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
              ],
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteConstants.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteConstants.chores,
                builder: (context, state) => const ChoresScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteConstants.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteConstants.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RouteConstants.newExpense,
        builder: (context, state) => const NewExpenseScreen(),
      ),
      GoRoute(
        path: RouteConstants.expenseDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ExpenseDetailScreen(transactionId: id);
        },
      ),
    ],
  );
});
