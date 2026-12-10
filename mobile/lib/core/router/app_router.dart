import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/auth_controller.dart';
import '../../ui/features/assistant/reminders_screen.dart';
import '../../ui/features/auth/login_screen.dart';
import '../../ui/features/auth/onboarding_screen.dart';
import '../../ui/features/community/community_screen.dart';
import '../../ui/features/crops/crops_hub_screen.dart';
import '../../ui/features/disease_network/disease_network_screen.dart';
import '../../ui/features/farm/farm_profile_screen.dart';
import '../../ui/features/finance/finance_screen.dart';
import '../../ui/features/harvest/harvest_screen.dart';
import '../../ui/features/irrigation/irrigation_screen.dart';
import '../../ui/features/marketplace/marketplace_screen.dart';
import '../../ui/features/more/more_screen.dart';
import '../../ui/features/selling/smart_selling_screen.dart';
import '../../ui/features/splash/splash_screen.dart';
import '../../ui/features/storage/storage_screen.dart';
import '../../ui/features/today/today_screen.dart';
import '../../ui/features/weather/weather_alerts_screen.dart';

GoRouter buildAppRouter(AuthController auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final atSplash = location == '/splash';
      if (auth.isLoading) {
        return atSplash ? null : '/splash';
      }
      final loggedIn = auth.user != null;
      final loggingIn = location == '/login';
      final atOnboarding = location == '/onboarding';

      if (!loggedIn) {
        return loggingIn ? null : '/login';
      }
      if (!auth.user!.isProfileComplete) {
        return atOnboarding ? null : '/onboarding';
      }
      if (atSplash || loggingIn || atOnboarding) {
        return '/today';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _FarmerShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/farm',
                builder: (context, state) => const FarmProfileScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/crops',
              builder: (context, state) {
                final tab =
                    state.uri.queryParameters['tab'] == 'health' ? 2 : 0;
                return CropsHubScreen(initialTab: tab);
              },
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/money',
                builder: (context, state) => const FinanceScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/more', builder: (context, state) => const MoreScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/irrigation',
        builder: (context, state) => const IrrigationScreen(),
      ),
      GoRoute(
        path: '/weather',
        builder: (context, state) => const WeatherAlertsScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/disease-network',
        builder: (context, state) => const DiseaseNetworkScreen(),
      ),
      GoRoute(
        path: '/marketplace',
        builder: (context, state) => const MarketplaceScreen(),
      ),
      GoRoute(
        path: '/harvest',
        builder: (context, state) => const HarvestScreen(),
      ),
      GoRoute(
        path: '/storage',
        builder: (context, state) => StorageScreen(
          initialYield:
              double.tryParse(state.uri.queryParameters['yield'] ?? ''),
          initialCrop: state.uri.queryParameters['crop'],
        ),
      ),
      GoRoute(
        path: '/selling',
        builder: (context, state) => SmartSellingScreen(
          initialYield:
              double.tryParse(state.uri.queryParameters['yield'] ?? ''),
          initialCrop: state.uri.queryParameters['crop'],
        ),
      ),
      GoRoute(
        path: '/community',
        builder: (context, state) => const CommunityScreen(),
      ),
    ],
  );
}

class _FarmerShellScaffold extends StatelessWidget {
  const _FarmerShellScaffold({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) => navigationShell.goBranch(idx,
            initialLocation: idx == navigationShell.currentIndex),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.today), label: l10n.tabToday),
          NavigationDestination(
              icon: const Icon(Icons.agriculture), label: l10n.tabMyFarm),
          NavigationDestination(
              icon: const Icon(Icons.eco), label: l10n.tabCrops),
          NavigationDestination(
              icon: const Icon(Icons.account_balance_wallet),
              label: l10n.tabMoney),
          NavigationDestination(
              icon: const Icon(Icons.menu), label: l10n.tabMore),
        ],
      ),
    );
  }
}
