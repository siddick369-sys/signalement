// =============================================================
//  MENU LATÉRAL DE NAVIGATION — SIGNALEMENT URBAIN
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Siddick/register_screen.dart';
import '../providers/signalements_provider.dart';
import '../screens/admin/moderation_dashboard_screen.dart';
import '../theme/app_theme.dart';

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
    final theme = Theme.of(context);
    return Drawer(
      child: Consumer<AuthSessionProvider>(
        builder: (context, auth, _) {
          final isConnected = auth.isAuthenticated;
          final username = auth.username ?? 'Visiteur';

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  MediaQuery.of(context).padding.top + AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.navy, AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      child: Icon(
                        isConnected ? Icons.person_rounded : Icons.visibility_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      isConnected ? username : 'Mode visiteur',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isConnected
                          ? 'Session sécurisée active'
                          : 'Consultation libre des signalements',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.view_agenda_outlined),
                      title: const Text('Signalements'),
                      selected: currentIndex == 0,
                      onTap: () {
                        Navigator.pop(context);
                        onSelectPage(0);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.map_outlined),
                      title: const Text('Carte interactive'),
                      selected: currentIndex == 1,
                      onTap: () {
                        Navigator.pop(context);
                        onSelectPage(1);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline),
                      title: const Text('Nouveau signalement'),
                      onTap: () {
                        Navigator.pop(context);
                        if (isConnected) {
                          Navigator.pushNamed(context, '/create');
                        } else {
                          VisitorGuard.navigateToLogin(context);
                        }
                      },
                    ),
                    const Divider(height: AppSpacing.lg),
                    ListTile(
                      leading: const Icon(Icons.forum_outlined, color: AppColors.primary),
                      title: const Text('Messages privés'),
                      subtitle: const Text('Conversations avec consentement'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/chat');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: const Text('Synchronisation hors ligne'),
                      subtitle: const Text('Signalements en attente'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/offline-queue');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.account_circle_outlined),
                      title: const Text('Mon compte'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/profile');
                      },
                    ),
                    if (auth.isModeratorOrAdmin)
                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary),
                        title: const Text('Espace modération'),
                        subtitle: Text(auth.isAdmin ? 'Administrateur' : 'Modérateur'),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ModerationDashboardScreen(),
                            ),
                          );
                        },
                      ),
                    if (ApiConfig.isProductionOnline)
                      const ListTile(
                        leading: Icon(Icons.cloud_done_outlined, color: AppColors.teal),
                        title: Text('Serveur Cloud HTTPS'),
                        subtitle: Text('Connexion sécurisée automatique'),
                      )
                    else
                      ListTile(
                        leading: const Icon(Icons.wifi_tethering),
                        title: const Text('IP du serveur local'),
                        subtitle: Text('${ApiConfig.serverIp} (${ApiConfig.scheme.toUpperCase()})'),
                        onTap: () async {
                          final rootContext = context;
                          Navigator.pop(context);
                          final ctrl = TextEditingController(text: ApiConfig.serverIp);
                          final saved = await showDialog<String>(
                            context: rootContext,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Adresse IP du serveur'),
                              content: TextField(
                                controller: ctrl,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'IP du serveur',
                                  hintText: 'ex: 192.168.43.100',
                                ),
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
                          }
                        },
                      ),
                    const Divider(height: AppSpacing.lg),
                    if (isConnected)
                      ListTile(
                        leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
                        title: const Text(
                          'Se déconnecter',
                          style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          auth.logout(context);
                        },
                      )
                    else ...[
                      ListTile(
                        leading: Icon(Icons.login_rounded, color: theme.colorScheme.primary),
                        title: Text(
                          'Se connecter',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          VisitorGuard.navigateToLogin(context);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.person_add_alt_1_outlined),
                        title: const Text('Créer un compte'),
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
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Signalement Urbain • Ngaoundéré',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
