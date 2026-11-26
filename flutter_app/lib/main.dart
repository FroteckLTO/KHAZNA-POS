import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_strings.dart';
import 'models/pos_models.dart';
import 'screens/bills_screen.dart';
import 'screens/closing_screen.dart';
import 'screens/debts_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pos_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stock_screen.dart';
import 'services/pos_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = PosStore();
  await store.init();
  runApp(KhaznaApp(store: store));
}

class KhaznaApp extends StatefulWidget {
  final PosStore store;
  const KhaznaApp({super.key, required this.store});

  @override
  State<KhaznaApp> createState() => _KhaznaAppState();
}

class _KhaznaAppState extends State<KhaznaApp> {
  int _tabIndex = 0;
  String? _selectedPosCategoryId;

  ThemeMode _toFlutterTheme(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  void _showAlertsDialog(BuildContext context, List<OwnerAlert> alerts) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Alertes (${alerts.length})'),
        content: SizedBox(
          width: 340,
          child: alerts.isEmpty
              ? const Text('Aucune alerte.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: alerts.length,
                  itemBuilder: (_, i) {
                    final a = alerts[i];
                    return ListTile(
                      leading: Icon(
                        a.isCritical ? Icons.error_outline : Icons.warning_amber,
                        color: a.isCritical ? Theme.of(ctx).colorScheme.error : Colors.orange,
                      ),
                      title: Text(a.title),
                      subtitle: Text(a.description),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final lang = store.language;
        final isRtl = lang == AppLanguage.ar;

        return MaterialApp(
          title: store.shop?.name ?? 'Khazna POS',
          debugShowCheckedModeBanner: false,
          themeMode: _toFlutterTheme(store.themeMode),
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF14B8A6),
              brightness: Brightness.dark,
            ),
          ),
          locale: Locale(lang.name),
          supportedLocales: const [Locale('fr'), Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Builder(
            builder: (ctx) {
              if (!store.initialized) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              if (store.shop == null) {
                return OnboardingScreen(store: store);
              }
              if (store.currentUser == null) {
                return LoginScreen(store: store);
              }

              final isOwner = store.isOwner;
              final alerts = isOwner ? store.getOwnerAlerts() : <OwnerAlert>[];

              final destinations = isOwner
                  ? [
                      NavigationDestination(icon: const Icon(Icons.point_of_sale), label: AppStrings.get(lang, 'tabPos')),
                      NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), label: AppStrings.get(lang, 'tabStock')),
                      NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), label: AppStrings.get(lang, 'tabBills')),
                      NavigationDestination(icon: const Icon(Icons.account_balance_wallet_outlined), label: AppStrings.get(lang, 'tabDebts')),
                      NavigationDestination(icon: const Icon(Icons.lock_clock_outlined), label: AppStrings.get(lang, 'tabClosing')),
                    ]
                  : [
                      NavigationDestination(icon: const Icon(Icons.point_of_sale), label: AppStrings.get(lang, 'tabPos')),
                      NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), label: AppStrings.get(lang, 'tabBills')),
                    ];

              final safeIndex = _tabIndex.clamp(0, destinations.length - 1);

              Widget body;
              if (!isOwner) {
                body = safeIndex == 0
                    ? PosScreen(
                        store: store,
                        selectedCategoryId: _selectedPosCategoryId,
                        onSelectCategory: (c) => setState(() => _selectedPosCategoryId = c),
                      )
                    : BillsScreen(store: store);
              } else {
                switch (safeIndex) {
                  case 0:
                    body = PosScreen(
                      store: store,
                      selectedCategoryId: _selectedPosCategoryId,
                      onSelectCategory: (c) => setState(() => _selectedPosCategoryId = c),
                    );
                    break;
                  case 1:
                    body = StockScreen(store: store);
                    break;
                  case 2:
                    body = BillsScreen(store: store);
                    break;
                  case 3:
                    body = DebtsScreen(store: store);
                    break;
                  case 4:
                  default:
                    body = ClosingScreen(store: store);
                    break;
                }
              }

              return Scaffold(
                appBar: AppBar(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(store.shop!.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(store.currentUser!.name, style: Theme.of(ctx).textTheme.bodySmall),
                    ],
                  ),
                  actions: [
                    if (isOwner) ...[
                      IconButton(
                        onPressed: () => _showAlertsDialog(ctx, alerts),
                        icon: Badge.count(
                          count: alerts.length,
                          isLabelVisible: alerts.isNotEmpty,
                          child: const Icon(Icons.notifications_outlined),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.of(ctx).push(
                            MaterialPageRoute<void>(
                              builder: (_) => Scaffold(
                                appBar: AppBar(title: Text(AppStrings.get(lang, 'settingsTitle'))),
                                body: SettingsScreen(store: store),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _tabIndex = 0;
                          _selectedPosCategoryId = null;
                        });
                        store.logout();
                      },
                      tooltip: AppStrings.get(lang, 'logout'),
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
                body: RefreshIndicator(
                  onRefresh: () => store.reloadFromDisk(),
                  child: body,
                ),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: safeIndex,
                  onDestinationSelected: (idx) {
                    setState(() {
                      if (idx == 0 && _tabIndex == 0) {
                        _selectedPosCategoryId = null;
                      }
                      _tabIndex = idx;
                    });
                  },
                  destinations: destinations,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
