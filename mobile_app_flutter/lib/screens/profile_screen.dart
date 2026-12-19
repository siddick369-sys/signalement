// =============================================================
//  ÉCRAN PROFIL UTILISATEUR & GESTION DE SESSION
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Siddick/register_screen.dart';
import '../providers/signalements_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';
import 'admin/moderation_dashboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthSessionProvider>();
    final sigProv = context.watch<SignalementsProvider>();
    final isConnected = auth.isAuthenticated;

    final int myLoadedCount = isConnected && auth.userId != null
        ? sigProv.items.where((s) => s.userId == auth.userId).length
        : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon compte')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppSurfaceCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: (isConnected ? AppColors.primary : AppColors.teal)
                          .withValues(alpha: 0.14),
                      child: Icon(
                        isConnected ? Icons.person_rounded : Icons.person_outline_rounded,
                        size: 38,
                        color: isConnected ? AppColors.primary : AppColors.teal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      isConnected ? (auth.username ?? 'Citoyen') : 'Mode visiteur',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StatusPill(
                      label: isConnected ? 'Session active sécurisée' : 'Consultation libre',
                      color: isConnected ? AppColors.success : AppColors.info,
                      icon: isConnected ? Icons.verified_user_outlined : Icons.visibility_outlined,
                    ),
                    if (isConnected) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _miniMetric(context, '$myLoadedCount', 'Mes signalements\n(chargés)'),
                          _miniMetric(
                            context,
                            ApiConfig.isSecureHttps ? 'HTTPS' : 'HTTP',
                            'Transport\nréseau',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(title: 'Actions rapides'),
              const SizedBox(height: AppSpacing.sm),
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (isConnected)
                      ListTile(
                        leading: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                        title: const Text('Nouveau signalement'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, '/create'),
                      ),
                    if (isConnected) const Divider(height: 1),
                    if (auth.isModeratorOrAdmin) ...[
                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary),
                        title: const Text('Espace modération'),
                        subtitle: Text(auth.isAdmin ? 'Administrateur' : 'Modérateur'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ModerationDashboardScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      leading: const Icon(Icons.sync_rounded, color: AppColors.teal),
                      title: const Text('Synchronisation hors ligne'),
                      subtitle: const Text('Voir les signalements en attente'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(context, '/offline-queue'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (isConnected)
                OutlinedButton.icon(
                  onPressed: () async {
                    await auth.logout(context);
                    if (context.mounted) Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Se déconnecter'),
                )
              else ...[
                ElevatedButton.icon(
                  onPressed: () => VisitorGuard.navigateToLogin(context),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Se connecter'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Créer un compte'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniMetric(BuildContext context, String value, String label) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}
