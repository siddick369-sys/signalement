// =============================================================
//  LOT G — Espace d'administration : Signalements d'utilisateurs et sanctions
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../services/p7_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui_components.dart';

class UserReportsScreen extends StatefulWidget {
  const UserReportsScreen({super.key});

  @override
  State<UserReportsScreen> createState() => _UserReportsScreenState();
}

class _UserReportsScreenState extends State<UserReportsScreen> {
  List<Map<String, dynamic>> _reports = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthSessionProvider>();
      final items = await P7ApiService(token: auth.token).adminListUserReports();
      if (!mounted) return;
      setState(() {
        _reports = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openSanctionDialog(Map<String, dynamic> report) async {
    String action = 'warning';
    final reasonCtrl = TextEditingController();
    const actions = {
      'none': 'Aucune sanction',
      'warning': 'Avertissement',
      'suspend': 'Suspendre 24h',
      'ban': 'Bloquer définitivement',
      'reactivate': 'Réactiver le compte',
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Décision — ${report['reported_username']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: action,
                decoration: const InputDecoration(labelText: 'Sanction'),
                items: actions.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => action = v ?? 'none'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Motif (obligatoire)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Valider')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Un motif est obligatoire.')),
      );
      return;
    }
    try {
      final auth = context.read<AuthSessionProvider>();
      await P7ApiService(token: auth.token).adminSanctionUser(
        userId: report['reported_user_id'].toString(),
        action: action,
        reason: reasonCtrl.text.trim(),
        durationHours: action == 'suspend' ? 24 : null,
        reportId: report['id'].toString(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Décision enregistrée.')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signalements utilisateurs'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.gpp_maybe_outlined,
                  title: 'Accès impossible',
                  message: _error!,
                  actionLabel: 'Réessayer',
                  onAction: _load,
                )
              : _reports.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.verified_user_outlined,
                      title: 'Aucun signalement utilisateur',
                      message: 'La file de modération utilisateurs est vide.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _reports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) {
                        final r = _reports[index];
                        return AppSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Cible : ${r['reported_username']} (${r['reason']})',
                                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(
                                    r['status']?.toString().toUpperCase() ?? '',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('Déclarant : ${r['reporter_username']}', style: theme.textTheme.bodySmall),
                              if ((r['description']?.toString() ?? '').isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(r['description'].toString(), style: theme.textTheme.bodySmall),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              Align(
                                alignment: Alignment.centerRight,
                                child: ElevatedButton.icon(
                                  onPressed: () => _openSanctionDialog(r),
                                  icon: const Icon(Icons.gavel, size: 16),
                                  label: const Text('Décider'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
