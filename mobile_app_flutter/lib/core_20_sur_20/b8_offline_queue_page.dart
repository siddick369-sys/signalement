// =============================================================
//  B8 — Écran de gestion de la file d'attente hors-ligne
//  Permet de consulter les signalements en attente, voir les erreurs
//  et déclencher manuellement la synchronisation.
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../providers/signalements_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_svg_icons.dart';
import '../widgets/ui_components.dart';
import 'b2_sqlite_db.dart';
import 'b8_offline_queue.dart';

class B8OfflineQueuePage extends StatefulWidget {
  const B8OfflineQueuePage({super.key});

  @override
  State<B8OfflineQueuePage> createState() => _B8OfflineQueuePageState();
}

class _B8OfflineQueuePageState extends State<B8OfflineQueuePage> {
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  bool _syncing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    setState(() => _loading = true);
    final items = await B2SqliteDb.getPendingSync();
    if (!mounted) return;
    setState(() {
      _pending = items;
      _loading = false;
    });
  }

  Future<void> _syncNow() async {
    final auth = context.read<AuthSessionProvider>();
    final sigProv = context.read<SignalementsProvider>();
    setState(() {
      _syncing = true;
      _statusMessage = null;
    });

    final result = await B8OfflineQueue.syncPending(
      auth.token,
      onSynced: () => sigProv.fetchSignalements(token: auth.token),
    );

    if (!mounted) return;
    setState(() {
      _syncing = false;
      _statusMessage = result.summary;
    });
    await _loadPending();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Synchronisation hors ligne'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: _loading ? null : _loadPending,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(
                        title: 'File d\'attente locale',
                        subtitle:
                            'Les signalements créés sans réseau sont sauvegardés et prêts à être envoyés.',
                        trailing: StatusPill(
                          label: '${_pending.length} en attente',
                          color: _pending.isEmpty ? AppColors.success : AppColors.warning,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElevatedButton.icon(
                        onPressed: _syncing || _pending.isEmpty ? null : _syncNow,
                        icon: _syncing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : AppSvgIcons.sync(color: Colors.white, size: 18),
                        label: Text(
                          _syncing
                              ? 'Synchronisation en cours...'
                              : 'Synchroniser maintenant (${_pending.length})',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      if (_statusMessage != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
                          ),
                          child: Text(
                            _statusMessage!,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _pending.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.cloud_done_rounded,
                            iconColor: AppColors.success,
                            title: 'Tout est synchronisé',
                            message: 'Aucun signalement n\'est en attente d\'envoi sur cet appareil.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              0,
                              AppSpacing.lg,
                              AppSpacing.xl,
                            ),
                            itemCount: _pending.length,
                            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (ctx, i) {
                              final item = _pending[i];
                              final err = item['last_error']?.toString();
                              final hasErr = err != null && err.isNotEmpty;
                              final color = hasErr ? AppColors.danger : AppColors.warning;
                              return AppSurfaceCard(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(AppRadius.md),
                                      ),
                                      child: Icon(
                                        hasErr ? Icons.error_outline_rounded : Icons.schedule_rounded,
                                        color: color,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (item['titre'] ?? 'Sans titre').toString(),
                                            style: theme.textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${item['type']} • Urgence : ${item['urgence']}',
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            hasErr
                                                ? 'Échec : $err'
                                                : 'En attente de réseau (stockage local)',
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (hasErr)
                                      IconButton(
                                        icon: const Icon(Icons.refresh_rounded, color: AppColors.teal),
                                        tooltip: 'Réessayer',
                                        onPressed: _syncing ? null : _syncNow,
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
