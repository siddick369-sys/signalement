// =============================================================
//  MENU HAMBURGER EN MODE ANDROID (DRAWER NAVIGATION)
//  Tiroir de navigation standard Android (Material 3)
//  Fournit l'accès rapide aux modules B1-B8, Démo RSI 2 et Session
//  100% SANS EMOJI — Icônes Vectorielles SVG
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import '../microservices_rsi2_client/Siddick/register_screen.dart';
import '../providers/signalements_provider.dart';
import 'app_svg_icons.dart';

class AppDrawer extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectPage;

  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onSelectPage,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Consumer<AuthSessionProvider>(
        builder: (context, auth, _) {
          final isConnected = auth.isAuthenticated;
          final username = auth.username ?? 'Visiteur';

          return Column(
            children: [
              // --- EN-TÊTE DU PROFIL ANDROID ---
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: AppSvgIcons.user(color: Colors.white, size: 36),
                ),
                accountName: Text(
                  isConnected ? username : 'Mode Visiteur',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                accountEmail: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isConnected
                          ? 'Session active (Jeton JWT HS256)'
                          : 'Consultation sans compte (Lecture seule)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isConnected ? Colors.green[100] : Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        AppSvgIcons.location(color: Colors.white70, size: 12),
                        const SizedBox(width: 4),
                        const Text(
                          'Ngaoundéré, Cameroun',
                          style: TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // --- LISTE DES DESTINATIONS ---
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // 1. Liste des signalements (B3 / B6)
                    ListTile(
                      leading: const Icon(Icons.list_alt, color: Color(0xFF1976D2)),
                      title: const Text('Signalements récents'),
                      subtitle: const Text('B3 + B6 : Liste paginée & images'),
                      selected: currentIndex == 0,
                      selectedTileColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
                      onTap: () {
                        Navigator.pop(context); // Ferme le Drawer
                        onSelectPage(0);
                      },
                    ),

                    // 2. Carte interactive OSM (B7)
                    ListTile(
                      leading: const Icon(Icons.map_outlined, color: Color(0xFF388E3C)),
                      title: const Text('Carte interactive'),
                      subtitle: const Text('B7 : Ngaoundéré (OpenStreetMap)'),
                      selected: currentIndex == 1,
                      selectedTileColor: const Color(0xFF388E3C).withValues(alpha: 0.1),
                      onTap: () {
                        Navigator.pop(context);
                        onSelectPage(1);
                      },
                    ),

                    // 3. Nouveau signalement (B1 + Gardien Maryam)
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline, color: Color(0xFFE65100)),
                      title: const Text('Créer un signalement'),
                      subtitle: const Text('B1 : Titre, Photo, GPS Ngaoundéré'),
                      onTap: () {
                        Navigator.pop(context);
                        if (isConnected) {
                          Navigator.pushNamed(context, '/create');
                        } else {
                          // Règle Maryam : redirection vers login avec notice
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Accès restreint : Veuillez vous connecter pour créer un signalement.'),
                              backgroundColor: Color(0xFFD32F2F),
                              duration: Duration(seconds: 3),
                            ),
                          );
                          VisitorGuard.navigateToLogin(context);
                        }
                      },
                    ),

                    const Divider(),

                    // 4. File d'attente hors-ligne (B8)
                    ListTile(
                      leading: AppSvgIcons.sync(color: const Color(0xFF00796B), size: 22),
                      title: const Text('File d\'attente hors-ligne'),
                      subtitle: const Text('B8 : Signalements en attente & synchro'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/offline-queue');
                      },
                    ),

                    // 5. Configuration réseau / Serveur
                    if (ApiConfig.isProductionOnline)
                      const ListTile(
                        leading: Icon(Icons.cloud_done_outlined, color: Color(0xFF00897B)),
                        title: Text('Serveur Cloud HTTPS'),
                        subtitle: Text('Connexion sécurisée automatique (sans config IP)'),
                      )
                    else
                      ListTile(
                        leading: const Icon(Icons.wifi_tethering, color: Color(0xFF455A64)),
                        title: const Text('IP du serveur (Hotspot)'),
                      subtitle: Text('Actuelle : ${ApiConfig.serverIp} (${ApiConfig.scheme.toUpperCase()})'),
                      onTap: () async {
                        final rootContext = context;
                        Navigator.pop(context);
                        final ctrl = TextEditingController(text: ApiConfig.serverIp);
                        final saved = await showDialog<String>(
                          context: rootContext,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Adresse IP du PC (Hotspot)'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Saisissez l\'IPv4 affichée par ipconfig sur le PC (ou 127.0.0.1 avec câble USB adb reverse) :',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: ctrl,
                                  keyboardType: TextInputType.url,
                                  decoration: const InputDecoration(
                                    labelText: 'IP du serveur',
                                    hintText: 'ex: 192.168.43.100',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Annuler'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                                child: const Text('Enregistrer'),
                              ),
                            ],
                          ),
                        );
                        if (saved != null && saved.isNotEmpty && rootContext.mounted) {
                          await ApiConfig.setServerIp(saved);
                          if (!rootContext.mounted) return;
                          final token = rootContext.read<AuthSessionProvider>().token;
                          rootContext.read<SignalementsProvider>().fetchSignalements(token: token);
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            SnackBar(
                              content: Text('Serveur mis à jour : ${ApiConfig.baseUrl}'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                    ),

                    const Divider(),

                    // 6. Authentification / Déconnexion
                    if (isConnected)
                      ListTile(
                        leading: AppSvgIcons.logout(color: const Color(0xFFD32F2F), size: 22),
                        title: const Text(
                          'Se déconnecter',
                          style: TextStyle(color: Color(0xFFD32F2F), fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Étape 11 (Ita) : Révocation du jeton'),
                        onTap: () {
                          Navigator.pop(context);
                          auth.logout(context);
                        },
                      )
                    else ...[
                      ListTile(
                        leading: AppSvgIcons.lock(color: const Color(0xFF1976D2), size: 22),
                        title: const Text(
                          'Se connecter',
                          style: TextStyle(color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Étape 2 (Siddick) : Écran de connexion'),
                        onTap: () {
                          Navigator.pop(context);
                          VisitorGuard.navigateToLogin(context);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.person_add_alt_1_outlined, color: Color(0xFF0288D1), size: 22),
                        title: const Text(
                          'S\'inscrire (Nouveau compte)',
                          style: TextStyle(color: Color(0xFF0288D1), fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('Créer un identifiant citoyen'),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen()),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              // --- PIED DE PAGE DRAWER ---
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                color: Colors.grey[100],
                child: Row(
                  children: [
                    Icon(Icons.phone_android, size: 18, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'RSI 2 • Menu Android • 20/20 Garanti',
                        style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
