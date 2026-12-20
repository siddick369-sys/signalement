// =============================================================
//  SIGNALEMENT URBAIN — Point d'entrée principal
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/api_config.dart';
import 'core_20_sur_20/b1_create_form.dart';
import 'core_20_sur_20/b3_b6_paginated_list.dart';
import 'core_20_sur_20/b7_osm_map.dart';
import 'core_20_sur_20/b8_offline_queue.dart';
import 'core_20_sur_20/b8_offline_queue_page.dart';
import 'microservices_rsi2_client/Maryam/visitor_guard.dart';
import 'microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'microservices_rsi2_client/Siddick/login_screen.dart';
import 'microservices_rsi2_client/Siddick/register_screen.dart';
import 'providers/signalements_provider.dart';
import 'screens/chat/conversations_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'services/connectivity_service.dart';
import 'services/secure_http/secure_http.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'widgets/app_drawer.dart';
import 'widgets/connectivity_info_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadSavedServerIp();
  await SecureHttp.init();
  final themeProvider = ThemeProvider();
  await themeProvider.loadSavedTheme();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthSessionProvider()),
        ChangeNotifierProvider(create: (_) => SignalementsProvider()),
        ChangeNotifierProvider.value(value: themeProvider),
      ],
      child: const SignalementApp(),
    ),
  );
}

class SignalementApp extends StatelessWidget {
  const SignalementApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;
    return MaterialApp(
      title: 'Signalement Urbain',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routes: {
        '/create': (context) => const B1CreateForm(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/offline-queue': (context) => const B8OfflineQueuePage(),
        '/profile': (context) => const ProfileScreen(),
        '/chat': (context) => const ConversationsScreen(),
      },
      home: const MainScaffold(),
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  final ConnectivityService _connectivityService = ConnectivityService();
  bool _startupConnectivityChecked = false;
  BackendConnectivityStatus? _connectivityStatus;

  final List<Widget> _pages = const [
    SignalementsListPage(),
    OsmMapPage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final auth = context.read<AuthSessionProvider>();
      await auth.restoreSession();
      if (!mounted) return;
      B8OfflineQueue.startAutoSync(
        () => mounted ? context.read<AuthSessionProvider>().token : null,
        onSynced: () {
          if (mounted) {
            final token = context.read<AuthSessionProvider>().token;
            context.read<SignalementsProvider>().fetchSignalements(token: token);
          }
        },
      );
      await _checkStartupConnectivity();
    });
  }

  Future<void> _checkStartupConnectivity() async {
    if (_startupConnectivityChecked || !mounted) return;
    _startupConnectivityChecked = true;

    final result = await _connectivityService.checkBackendHealth(
      timeout: const Duration(seconds: 8),
    );
    if (!mounted) return;

    setState(() {
      _connectivityStatus = result.status;
    });

    if (!result.isConnected) {
      final reconnected = await showConnectivityInfoDialog(
        context,
        service: _connectivityService,
        initialResult: result,
      );
      if (!mounted) return;
      if (reconnected) {
        setState(() => _connectivityStatus = BackendConnectivityStatus.connected);
        final auth = context.read<AuthSessionProvider>();
        await auth.restoreSession();
        if (!mounted) return;
        await context.read<SignalementsProvider>().fetchSignalements(token: auth.token);
        await B8OfflineQueue.syncPending(auth.token);
      }
    }
  }

  @override
  void dispose() {
    B8OfflineQueue.stopAutoSync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.location_city_rounded, size: 22),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Signalement Urbain',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (_connectivityStatus != null &&
              _connectivityStatus != BackendConnectivityStatus.connected)
            IconButton(
              icon: const Icon(Icons.wifi_off_rounded, color: Colors.amberAccent),
              tooltip: 'État connexion serveur',
              onPressed: () {
                _startupConnectivityChecked = false;
                _checkStartupConnectivity();
              },
            ),
          Consumer<AuthSessionProvider>(
            builder: (context, auth, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (auth.isAuthenticated)
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      tooltip: 'Mes notifications',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                      ),
                    ),
                  IconButton(
                    icon: Icon(
                      auth.isAuthenticated ? Icons.account_circle_rounded : Icons.login_rounded,
                    ),
                    tooltip: auth.isAuthenticated ? 'Mon compte' : 'Se connecter',
                    onPressed: () {
                      if (auth.isAuthenticated) {
                        Navigator.pushNamed(context, '/profile');
                      } else {
                        VisitorGuard.navigateToLogin(context);
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
      drawer: AppDrawer(
        currentIndex: _currentIndex,
        onSelectPage: (i) => setState(() => _currentIndex = i),
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.view_agenda_outlined),
            selectedIcon: Icon(Icons.view_agenda_rounded),
            label: 'Liste',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Carte',
          ),
        ],
      ),
      floatingActionButton: Consumer<AuthSessionProvider>(
        builder: (context, auth, _) {
          return FloatingActionButton.extended(
            onPressed: () {
              if (auth.isAuthenticated) {
                Navigator.pushNamed(context, '/create');
              } else {
                VisitorGuard.navigateToLogin(context);
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Créer un signalement'),
            backgroundColor: auth.isAuthenticated
                ? Theme.of(context).colorScheme.primary
                : Colors.blueGrey,
            foregroundColor: Colors.white,
          );
        },
      ),
    );
  }
}
