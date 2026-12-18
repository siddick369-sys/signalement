// =============================================================
//  Application de Signalement Urbain — RSI 2
//  Point d'entrée principal
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'microservices_rsi2_client/Maryam/visitor_guard.dart';
import 'microservices_rsi2_client/Siddick/login_screen.dart';
import 'microservices_rsi2_client/Siddick/register_screen.dart';
import 'providers/signalements_provider.dart';
import 'widgets/app_drawer.dart';
import 'widgets/app_svg_icons.dart';
import 'core_20_sur_20/b1_create_form.dart';
import 'core_20_sur_20/b3_b6_paginated_list.dart';
import 'core_20_sur_20/b7_osm_map.dart';
import 'core_20_sur_20/b8_offline_queue.dart';
import 'core_20_sur_20/b8_offline_queue_page.dart';
import 'config/api_config.dart';
import 'services/connectivity_service.dart';
import 'services/secure_http/secure_http.dart';
import 'widgets/connectivity_info_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadSavedServerIp();
  await SecureHttp.init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthSessionProvider()),
        ChangeNotifierProvider(create: (_) => SignalementsProvider()),
      ],
      child: const SignalementApp(),
    ),
  );
}

class SignalementApp extends StatelessWidget {
  const SignalementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Signalement Urbain — RSI 2',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1976D2)),
        useMaterial3: true,
      ),
      routes: {
        '/create': (context) => const B1CreateForm(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/offline-queue': (context) => const B8OfflineQueuePage(),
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
        title: const Text('Signalement Urbain'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
            icon: AppSvgIcons.menu(color: Colors.white, size: 24),
            tooltip: 'Menu de navigation Android',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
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
              if (auth.isAuthenticated) {
                return Row(
                  children: [
                    Text(auth.username ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      tooltip: 'Se déconnecter',
                      onPressed: () => auth.logout(context),
                    ),
                  ],
                );
              }
              return IconButton(
                icon: const Icon(Icons.login, color: Colors.white),
                tooltip: 'Se connecter',
                onPressed: () => VisitorGuard.navigateToLogin(context),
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
          NavigationDestination(icon: Icon(Icons.list), label: 'Liste'),
          NavigationDestination(icon: Icon(Icons.map), label: 'Carte'),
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
            icon: const Icon(Icons.add),
            label: const Text('Créer un signalement'),
            backgroundColor: auth.isAuthenticated ? const Color(0xFF1976D2) : Colors.grey,
          );
        },
      ),
    );
  }
}
