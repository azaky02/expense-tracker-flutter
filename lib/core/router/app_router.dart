import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/associations/presentation/associations_screens.dart';
import '../../features/backup/presentation/email_backup_screen.dart';
import '../../features/finishing/domain/finishing_rules.dart';
import '../../features/finishing/presentation/finishing_screens.dart';
import '../../features/auth/presentation/auth_screens.dart';
import '../../features/auth/presentation/setup_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/lock/presentation/recover_pin_screen.dart';
import '../../features/cars/presentation/car_report_screen.dart';
import '../../features/cars/presentation/cars_screens.dart';
import '../../features/installments/presentation/installments_screens.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/categories/presentation/category_management_screen.dart';
import '../../features/transactions/presentation/transaction_filters_screen.dart';
import '../../features/people/presentation/ledger_entry_form_screen.dart';
import '../../features/people/presentation/notifications_screen.dart';
import '../../features/people/presentation/people_screen.dart';
import '../../features/people/presentation/person_form_screen.dart';
import '../../features/people/presentation/person_screen.dart';
import '../../features/people/presentation/statement_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/lock/presentation/unlock_screen.dart';
import '../../features/payment_methods/presentation/add_card_screen.dart';
import '../../features/payment_methods/presentation/card_details_screen.dart';
import '../../features/payment_methods/presentation/edit_card_screen.dart';
import '../../features/payment_methods/presentation/payment_methods_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/backup/presentation/backup_screen.dart';
import '../../features/settings/presentation/account_sync_screen.dart';
import '../../features/settings/presentation/reminders_screen.dart';
import '../../features/settings/presentation/security_screen.dart';
import '../../features/stats/presentation/stats_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/add_transaction_screen.dart';
import '../../features/transactions/presentation/edit_transaction_screen.dart';
import '../../features/transactions/presentation/transactions_list_screen.dart';
import '../db/tables.dart';
import '../security/lock_provider.dart';
import '../settings/settings_provider.dart';
import 'scaffold_with_nav_bar.dart';

/// Bridges a Riverpod Ref's changes into a Listenable go_router can use for `refreshListenable`,
/// so lock/onboarding state changes re-run `redirect` without needing per-screen guards.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(lockProvider, (_, _) => notifyListeners());
    ref.listen(settingsProvider, (_, _) => notifyListeners());
    ref.listen(splashDoneProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final settings = ref.read(settingsProvider);
      // Welcome, sign-in and registration are all reachable before onboarding is complete.
      final goingToOnboarding = const {'/onboarding', '/login', '/register', '/setup'}.contains(state.matchedLocation);

      // Splash for 3 seconds at every start, then the PIN screen, then Home.
      if (!ref.read(splashDoneProvider)) {
        return state.matchedLocation == '/splash' ? null : '/splash';
      }
      if (state.matchedLocation == '/splash') return settings.hasOnboarded ? '/home' : '/onboarding';
      if (!settings.hasOnboarded) {
        return goingToOnboarding ? null : '/onboarding';
      }
      // Locking is a cover over the app (see app.dart), not a page, so the open page survives.
      // Users from before on-device sign-up (no mobile number yet) complete it once.
      if (settings.loaded && settings.userPhone.isEmpty) {
        return state.matchedLocation == '/setup' ? null : '/setup';
      }
      // Login/register stay reachable later (e.g. from More); only the welcome page is one-time.
      if (state.matchedLocation == '/onboarding' || state.matchedLocation == '/unlock') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/recover', builder: (context, state) => const RecoverPinScreen()),
      GoRoute(path: '/onboarding', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/setup', builder: (context, state) => const SetupScreen()),
      GoRoute(
        path: '/installments',
        builder: (context, state) => InstallmentsScreen(initialFilter: state.uri.queryParameters['kind']),
      ),
      GoRoute(path: '/backup/email', builder: (context, state) => const EmailBackupScreen()),
      GoRoute(path: '/finishing', builder: (context, state) => const FinishingProjectsScreen()),
      GoRoute(
        path: '/finishing/new',
        pageBuilder: (context, state) => const MaterialPage(fullscreenDialog: true, child: FinishingProjectFormScreen()),
      ),
      GoRoute(
        path: '/finishing/:id',
        builder: (context, state) => FinishingProjectScreen(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/finishing/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: FinishingProjectFormScreen(id: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(
        path: '/finishing/:id/event/:kind',
        pageBuilder: (context, state) => MaterialPage(
          fullscreenDialog: true,
          child: FinishingEventFormScreen(
            projectId: int.parse(state.pathParameters['id']!),
            kind: FinishingKind.parse(state.pathParameters['kind']!),
          ),
        ),
      ),
      GoRoute(path: '/associations', builder: (context, state) => const AssociationsScreen()),
      GoRoute(
        path: '/associations/new',
        pageBuilder: (context, state) => const MaterialPage(fullscreenDialog: true, child: AssociationFormScreen()),
      ),
      GoRoute(
        path: '/associations/:id',
        builder: (context, state) => AssociationDetailsScreen(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/associations/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: AssociationFormScreen(id: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(
        path: '/installments/new',
        pageBuilder: (context, state) => MaterialPage(
          key: ValueKey(state.uri.toString()),
          fullscreenDialog: true,
          child: InstallmentFormScreen(loan: state.uri.queryParameters['kind'] == 'loan'),
        ),
      ),
      GoRoute(
        path: '/installments/:id',
        builder: (context, state) => InstallmentDetailsScreen(installmentId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/installments/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: InstallmentFormScreen(installmentId: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(path: '/cars', builder: (context, state) => const CarsScreen()),
      GoRoute(path: '/fuel-prices', builder: (context, state) => const FuelPricesScreen()),
      GoRoute(
        path: '/cars/:id',
        builder: (context, state) => CarDetailsScreen(carId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/cars/:id/report',
        builder: (context, state) => CarReportScreen(carId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/cars/:id/expense',
        pageBuilder: (context, state) => MaterialPage(
          key: ValueKey(state.uri.toString()),
          fullscreenDialog: true,
          child: CarExpenseFormScreen(
            carId: int.parse(state.pathParameters['id']!),
            expenseId: int.tryParse(state.uri.queryParameters['edit'] ?? ''),
          ),
        ),
      ),
      GoRoute(path: '/unlock', builder: (context, state) => const UnlockScreen()),
      GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
      GoRoute(
        path: '/transactions/add',
        pageBuilder: (context, state) => MaterialPage(
          key: ValueKey(state.uri.toString()),
          fullscreenDialog: true,
          child: AddTransactionScreen(
            type: switch (state.uri.queryParameters['type']) {
              'income' => TransactionType.income,
              'transfer' => TransactionType.transfer,
              _ => TransactionType.expense,
            },
          ),
        ),
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: EditTransactionScreen(transactionId: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(
        path: '/cards/add',
        pageBuilder: (context, state) => const MaterialPage(fullscreenDialog: true, child: AddCardScreen()),
      ),
      GoRoute(
        path: '/cards/:id',
        builder: (context, state) => CardDetailsScreen(cardId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/cards/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: EditCardScreen(cardId: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(path: '/cards', builder: (context, state) => const PaymentMethodsScreen()),
      GoRoute(path: '/accounts', builder: (context, state) => const AccountsScreen()),
      GoRoute(
        path: '/accounts/new',
        pageBuilder: (context, state) => MaterialPage(
          fullscreenDialog: true,
          child: AccountFormScreen(
            type: AccountType.values.firstWhere((t) => t.name == state.uri.queryParameters['type'], orElse: () => AccountType.bank),
          ),
        ),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (context, state) => AccountDetailsScreen(accountId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/accounts/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: AccountFormScreen(accountId: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(path: '/budgets', builder: (context, state) => const BudgetsScreen()),
      GoRoute(path: '/security', builder: (context, state) => const SecurityScreen()),
      GoRoute(path: '/reminders', builder: (context, state) => const RemindersScreen()),
      GoRoute(
        path: '/modules',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: Text('modules.title'.tr())),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [Text('modules.hint'.tr()), const SizedBox(height: 12), const ModulesList()],
          ),
        ),
      ),
      GoRoute(path: '/stats', builder: (context, state) => const StatsScreen()),
      GoRoute(path: '/backup', builder: (context, state) => const BackupScreen()),
      GoRoute(
        path: '/transactions/filters',
        pageBuilder: (context, state) => const MaterialPage(fullscreenDialog: true, child: TransactionFiltersScreen()),
      ),
      GoRoute(
        path: '/ledger/new',
        pageBuilder: (context, state) => MaterialPage(
          key: ValueKey(state.uri.toString()),
          fullscreenDialog: true,
          child: LedgerEntryFormScreen(
            personId: int.tryParse(state.uri.queryParameters['personId'] ?? ''),
            settlement: state.uri.queryParameters['kind'] == 'settlement',
            entryId: state.uri.queryParameters['edit'],
          ),
        ),
      ),
      GoRoute(
        path: '/people/new',
        pageBuilder: (context, state) => const MaterialPage(fullscreenDialog: true, child: PersonFormScreen()),
      ),
      GoRoute(
        path: '/people/:id',
        builder: (context, state) => PersonScreen(personId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/people/:id/edit',
        pageBuilder: (context, state) =>
            MaterialPage(fullscreenDialog: true, child: PersonFormScreen(personId: int.parse(state.pathParameters['id']!))),
      ),
      GoRoute(
        path: '/people/:id/statement',
        builder: (context, state) => StatementScreen(personId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/account', builder: (context, state) => const AccountSyncScreen()),
      GoRoute(path: '/categories', builder: (context, state) => const CategoryManagementScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => ScaffoldWithNavBar(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (context, state) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/transactions', builder: (context, state) => const TransactionsListScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/people', builder: (context, state) => const PeopleScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen())],
          ),
        ],
      ),
    ],
  );
});
