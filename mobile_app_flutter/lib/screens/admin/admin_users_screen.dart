// =============================================================
//  P2 — GESTION DES UTILISATEURS & RÔLES (Administrateur uniquement)
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui_components.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<AdminUserSummary> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthSessionProvider>();
    try {
      final res = await AdminService.fetchUsers(token: auth.token ?? '');
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() {
          _users = res.users;
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Accès refusé ou erreur serveur (HTTP ${res.statusCode}).';
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger la liste des comptes.';
        _loading = false;
      });
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':
        return AppColors.danger;
      case 'moderator':
        return AppColors.primary;
      default:
        return AppColors.teal;
    }
  }

  Future<void> _changeRole(AdminUserSummary user) async {
    String selected = user.role;
    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Rôle de ${user.username}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: ['citizen', 'moderator', 'admin']
                .map((r) => ListTile(
                      leading: Icon(
                        selected == r
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected == r ? AppColors.primary : null,
                      ),
                      title: Text(r),
                      onTap: () => setModalState(() => selected = r),
                    ))
                .toList(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, selected),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == null || confirmed == user.role || !mounted) return;

    final auth = context.read<AuthSessionProvider>();
    final res = await AdminService.updateUserRole(
      token: auth.token ?? '',
      userId: user.id,
      newRole: confirmed,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? (res.ok ? 'Rôle mis à jour.' : 'Erreur.')),
        backgroundColor: res.ok ? AppColors.success : AppColors.danger,
      ),
    );
    if (res.ok) _loadUsers();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Utilisateurs & rôles'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadUsers),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.lock_outline_rounded,
                  iconColor: AppColors.danger,
                  title: 'Chargement impossible',
                  message: _error!,
                  actionLabel: 'Réessayer',
                  onAction: _loadUsers,
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (ctx, i) {
                        final u = _users[i];
                        final isSelf = u.id == auth.userId;
                        return AppSurfaceCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: _roleColor(u.role).withValues(alpha: 0.14),
                                child: Icon(Icons.person_outline, color: _roleColor(u.role)),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isSelf ? '${u.username} (vous)' : u.username,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    StatusPill(label: u.role.toUpperCase(), color: _roleColor(u.role)),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: isSelf ? null : () => _changeRole(u),
                                child: const Text('Modifier'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
    );
  }
}
