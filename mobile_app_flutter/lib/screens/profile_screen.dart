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
import '../services/local_cache_service.dart';
import '../services/p7_api_service.dart';
import '../services/photo_picker/photo_picker.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/ui_components.dart';
import 'admin/moderation_dashboard_screen.dart';
import 'admin/user_reports_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _avatarUrl = '';
  bool _notificationsEnabled = true;
  bool _busyAvatar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  Future<void> _loadProfile() async {
    final auth = context.read<AuthSessionProvider>();
    if (!auth.isAuthenticated) return;
    try {
      final profile = await P7ApiService(token: auth.token).getMyProfile();
      if (!mounted) return;
      setState(() {
        _avatarUrl = profile['avatar_url']?.toString() ?? '';
        _notificationsEnabled = profile['notifications_enabled'] != false;
      });
    } catch (_) {}
  }

  Future<void> _changeAvatar({required bool fromCamera}) async {
    final auth = context.read<AuthSessionProvider>();
    if (!auth.isAuthenticated || _busyAvatar) return;
    final photo = await UniversalPhotoPicker.pickAvatar(fromCamera: fromCamera);
    if (photo == null || !mounted) return;
    setState(() => _busyAvatar = true);
    try {
      final url = await P7ApiService(token: auth.token).uploadAvatar(photo);
      if (!mounted) return;
      setState(() {
        _avatarUrl = url;
        _busyAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil mise à jour.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteAvatar() async {
    final auth = context.read<AuthSessionProvider>();
    if (!auth.isAuthenticated || _busyAvatar) return;
    setState(() => _busyAvatar = true);
    try {
      await P7ApiService(token: auth.token).deleteAvatar();
      if (!mounted) return;
      setState(() {
        _avatarUrl = '';
        _busyAvatar = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil supprimée.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    final auth = context.read<AuthSessionProvider>();
    setState(() => _notificationsEnabled = value);
    try {
      await P7ApiService(token: auth.token).updateNotificationPreferences(value);
    } catch (e) {
      if (!mounted) return;
      setState(() => _notificationsEnabled = !value);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthSessionProvider>();
    final sigProv = context.watch<SignalementsProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final isConnected = auth.isAuthenticated;

    final int myLoadedCount = isConnected && auth.userId != null
        ? sigProv.items.where((s) => s.userId == auth.userId).length
        : 0;
    final cacheStats = LocalCacheService.instance.stats();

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
                      radius: 40,
                      backgroundColor: (isConnected ? AppColors.primary : AppColors.teal)
                          .withValues(alpha: 0.14),
                      backgroundImage: _avatarUrl.isNotEmpty ? NetworkImage(_avatarUrl) : null,
                      child: _busyAvatar
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : (_avatarUrl.isEmpty
                              ? Icon(
                                  isConnected ? Icons.person_rounded : Icons.person_outline_rounded,
                                  size: 40,
                                  color: isConnected ? AppColors.primary : AppColors.teal,
                                )
                              : null),
                    ),
                    if (isConnected) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: _busyAvatar ? null : () => _changeAvatar(fromCamera: false),
                            icon: const Icon(Icons.photo_library_outlined, size: 16),
                            label: const Text('Galerie'),
                          ),
                          TextButton.icon(
                            onPressed: _busyAvatar ? null : () => _changeAvatar(fromCamera: true),
                            icon: const Icon(Icons.camera_alt_outlined, size: 16),
                            label: const Text('Caméra'),
                          ),
                          if (_avatarUrl.isNotEmpty)
                            TextButton.icon(
                              onPressed: _busyAvatar ? null : _deleteAvatar,
                              icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                              label: const Text('Retirer', style: TextStyle(color: AppColors.danger)),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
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
                          _miniMetric(
                            context,
                            '${cacheStats['entries']}',
                            'Cache local\n(entrées)',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(title: 'Apparence & préférences'),
              const SizedBox(height: AppSpacing.sm),
              AppSurfaceCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Thème de l\'application', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Clair')),
                        ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Sombre')),
                        ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.settings_brightness_outlined), label: Text('Auto')),
                      ],
                      selected: {themeProv.themeMode},
                      onSelectionChanged: (s) => themeProv.setThemeMode(s.first),
                    ),
                    if (isConnected) ...[
                      const Divider(height: AppSpacing.lg),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Notifications push'),
                        subtitle: const Text('Alertes de statut et messages privés'),
                        value: _notificationsEnabled,
                        onChanged: _toggleNotifications,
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
                    if (isConnected)
                      ListTile(
                        leading: const Icon(Icons.forum_outlined, color: AppColors.primary),
                        title: const Text('Messages privés'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, '/chat'),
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
                      ListTile(
                        leading: const Icon(Icons.gpp_maybe_outlined, color: AppColors.warning),
                        title: const Text('Signalements utilisateurs'),
                        subtitle: const Text('Modération et sanctions'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UserReportsScreen(),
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
                    LocalCacheService.instance.clear();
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
