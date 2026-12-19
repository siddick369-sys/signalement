// =============================================================
//  P2 + P4-R3 — TABLEAU DE BORD & CENTRE DE MODÉRATION
//  Statistiques réelles, recherche, filtres combinables et pagination.
// =============================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core_20_sur_20/advanced_a2_a4_a5.dart';
import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../models/signalement.dart';
import '../../models/signalement_lifecycle.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui_components.dart';
import 'admin_users_screen.dart';
import 'moderation_detail_screen.dart';

typedef AdminListFetcher = Future<({List<Signalement> items, int total, int statusCode})> Function({
  required String token,
  int page,
  int perPage,
  String status,
  String type,
  String urgence,
  String query,
});

typedef AdminStatsFetcher = Future<AdminStats?> Function(String token);

class ModerationDashboardScreen extends StatefulWidget {
  const ModerationDashboardScreen({
    super.key,
    this.listFetcher,
    this.statsFetcher,
  });

  final AdminListFetcher? listFetcher;
  final AdminStatsFetcher? statsFetcher;

  @override
  State<ModerationDashboardScreen> createState() => _ModerationDashboardScreenState();
}

class _ModerationDashboardScreenState extends State<ModerationDashboardScreen> {
  static const int _pageSize = 20;

  final _searchCtrl = TextEditingController();
  AdminStats? _stats;
  final List<Signalement> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  int _currentPage = 1;
  int _total = 0;
  String? _error;
  String? _loadMoreError;
  String _statusFilter = '';
  String _urgenceFilter = '';

  bool get _hasMore => _items.length < _total;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _loadingMore = false;
      _currentPage = 1;
      _error = null;
      _loadMoreError = null;
    });
    final auth = context.read<AuthSessionProvider>();
    final token = auth.token ?? '';
    final fetchStats = widget.statsFetcher ?? AdminService.fetchStats;
    final fetchList = widget.listFetcher ?? AdminService.fetchSignalements;
    try {
      final statsFuture = fetchStats(token);
      final listFuture = fetchList(
        token: token,
        page: 1,
        perPage: _pageSize,
        status: _statusFilter,
        urgence: _urgenceFilter,
        query: _searchCtrl.text,
      );
      final stats = await statsFuture;
      final listRes = await listFuture;
      if (!mounted) return;
      if (listRes.statusCode != 200) {
        setState(() {
          _error = listRes.statusCode == 403
              ? 'Accès réservé aux modérateurs et administrateurs.'
              : 'Erreur serveur (HTTP ${listRes.statusCode}).';
          _loading = false;
        });
        return;
      }
      setState(() {
        _stats = stats;
        _items
          ..clear()
          ..addAll(listRes.items);
        _total = listRes.total;
        _currentPage = 1;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de joindre le serveur.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    final auth = context.read<AuthSessionProvider>();
    final token = auth.token ?? '';
    final nextPage = _currentPage + 1;
    final fetchList = widget.listFetcher ?? AdminService.fetchSignalements;
    try {
      final res = await fetchList(
        token: token,
        page: nextPage,
        perPage: _pageSize,
        status: _statusFilter,
        urgence: _urgenceFilter,
        query: _searchCtrl.text,
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final existingIds = _items.map((e) => e.id).toSet();
        final unique = res.items.where((e) => !existingIds.contains(e.id)).toList();
        setState(() {
          _items.addAll(unique);
          _total = res.total;
          _currentPage = nextPage;
          _loadingMore = false;
        });
      } else {
        setState(() {
          _loadMoreError = 'Erreur serveur (HTTP ${res.statusCode}).';
          _loadingMore = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadMoreError = 'Erreur réseau lors du chargement de la page suivante.';
        _loadingMore = false;
      });
    }
  }

  Widget _statCard(String label, int value, Color color) {
    return Expanded(
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace modération'),
        actions: [
          if (auth.isAdmin)
            IconButton(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Exporter CSV',
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final res = await AdminService.exportCsv(
                  token: auth.token ?? '',
                  status: _statusFilter,
                  urgence: _urgenceFilter,
                  query: _searchCtrl.text,
                );
                if (!mounted) return;
                if (res.ok) {
                  await Clipboard.setData(ClipboardData(text: res.csv));
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        res.truncated
                            ? 'Export CSV copié (tronqué à 2000 lignes — affinez les filtres).'
                            : 'Export CSV copié dans le presse-papiers.',
                      ),
                      backgroundColor: res.truncated ? AppColors.warning : AppColors.success,
                    ),
                  );
                } else {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Échec export CSV (${res.error}).'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              },
            ),
          if (auth.isAdmin)
            IconButton(
              icon: const Icon(Icons.manage_accounts_rounded),
              tooltip: 'Utilisateurs & rôles',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
              ),
            ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.admin_panel_settings_outlined,
                  iconColor: AppColors.danger,
                  title: 'Accès indisponible',
                  message: _error!,
                  actionLabel: 'Réessayer',
                  onAction: _loadAll,
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: RefreshIndicator(
                      onRefresh: _loadAll,
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          if (_stats != null) ...[
                            Row(
                              children: [
                                _statCard('Total', _stats!.total, AppColors.navy),
                                const SizedBox(width: 8),
                                _statCard('Reçus', _stats!.byStatus['RECEIVED'] ?? 0, AppColors.info),
                                const SizedBox(width: 8),
                                _statCard('Urgents', _stats!.urgentOpen, AppColors.danger),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _statCard('Examen', _stats!.byStatus['UNDER_REVIEW'] ?? 0, const Color(0xFF7C3AED)),
                                const SizedBox(width: 8),
                                _statCard('En cours', _stats!.byStatus['IN_PROGRESS'] ?? 0, AppColors.primary),
                                const SizedBox(width: 8),
                                _statCard('Résolus', _stats!.byStatus['RESOLVED'] ?? 0, AppColors.success),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                          TextField(
                            controller: _searchCtrl,
                            onSubmitted: (_) => _loadAll(),
                            decoration: InputDecoration(
                              hintText: 'Rechercher un titre ou une description...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.arrow_forward_rounded),
                                onPressed: _loadAll,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final entry in [
                                ('', 'Tous statuts'),
                                ('RECEIVED', 'Reçus'),
                                ('UNDER_REVIEW', 'Examen'),
                                ('IN_PROGRESS', 'En cours'),
                                ('RESOLVED', 'Résolus'),
                                ('REJECTED', 'Rejetés'),
                              ])
                                ChoiceChip(
                                  label: Text(entry.$2),
                                  selected: _statusFilter == entry.$1,
                                  onSelected: (_) {
                                    setState(() => _statusFilter = entry.$1);
                                    _loadAll();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final entry in [
                                ('', 'Toutes urgences'),
                                ('critique', 'Critique'),
                                ('moyen', 'Moyen'),
                                ('faible', 'Faible'),
                              ])
                                ChoiceChip(
                                  label: Text(entry.$2),
                                  selected: _urgenceFilter == entry.$1,
                                  onSelected: (_) {
                                    setState(() => _urgenceFilter = entry.$1);
                                    _loadAll();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SectionHeader(title: 'Dossiers (${_items.length} / $_total)'),
                          const SizedBox(height: AppSpacing.sm),
                          if (_items.isEmpty)
                            const EmptyStateView(
                              icon: Icons.inbox_outlined,
                              title: 'Aucun dossier',
                              message: 'Aucun signalement ne correspond à ces filtres.',
                            )
                          else ...[
                            for (final sig in _items)
                              AppSurfaceCard(
                                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                padding: const EdgeInsets.all(AppSpacing.md),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ModerationDetailScreen(signalement: sig),
                                    ),
                                  );
                                  if (mounted) _loadAll();
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sig.titre,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        StatusPill(
                                          label: SignalementLifecycle.label(sig.statut),
                                          color: SignalementLifecycle.color(sig.statut),
                                          icon: SignalementLifecycle.icon(sig.statut),
                                        ),
                                        A4UrgenceBadge(urgence: sig.urgence),
                                        A5ServiceBadge(service: sig.serviceCompetent),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            if (_loadMoreError != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                _loadMoreError!,
                                style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            if (_hasMore)
                              OutlinedButton.icon(
                                onPressed: _loadingMore ? null : _loadMore,
                                icon: _loadingMore
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.expand_more_rounded),
                                label: Text(
                                  _loadingMore
                                      ? 'Chargement...'
                                      : 'Charger plus (${_items.length}/$_total)',
                                ),
                              )
                            else
                              Center(
                                child: Text(
                                  'Fin des résultats ($_total)',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}
