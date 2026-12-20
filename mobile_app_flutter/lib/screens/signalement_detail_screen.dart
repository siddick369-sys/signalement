// =============================================================
//  ÉCRAN DÉTAILS D'UN SIGNALEMENT (P0 + P1 Cycle de vie)
//  Affiche photos, description complète, statut normalisé, timeline,
//  motif de rejet, urgence, service, localisation GPS, réactions (A2)
//  et suppression créateur.
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core_20_sur_20/advanced_a2_a4_a5.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../models/signalement.dart';
import '../models/signalement_lifecycle.dart';
import '../providers/signalements_provider.dart';
import '../services/p7_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_photo_gallery.dart';
import '../widgets/signalement_timeline.dart';
import '../widgets/ui_components.dart';
import 'report_user_dialog.dart';

class SignalementDetailScreen extends StatefulWidget {
  const SignalementDetailScreen({super.key, required this.signalementId});

  final String signalementId;

  @override
  State<SignalementDetailScreen> createState() => _SignalementDetailScreenState();
}

class _SignalementDetailScreenState extends State<SignalementDetailScreen> {
  bool _loadingHistory = false;
  SignalementHistoryResponse? _historyResponse;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadHistory();
    });
  }

  Signalement? _findSignalement(SignalementsProvider sigProv) {
    for (final item in sigProv.items) {
      if (item.id == widget.signalementId) {
        return item;
      }
    }
    return null;
  }

  Future<void> _loadHistory({bool refreshDetail = false}) async {
    final auth = context.read<AuthSessionProvider>();
    final sigProv = context.read<SignalementsProvider>();
    final current = _findSignalement(sigProv);

    if (current != null && current.isPendingOffline) {
      // Ne jamais interroger le serveur pour un brouillon purement hors ligne
      return;
    }

    setState(() => _loadingHistory = true);

    if (refreshDetail) {
      await sigProv.fetchSignalementDetail(widget.signalementId, token: auth.token);
    }

    final res = await sigProv.fetchSignalementHistory(
      widget.signalementId,
      token: auth.token,
      fallbackStatus: SignalementLifecycle.normalize(current?.statut),
    );
    if (!mounted) return;
    setState(() {
      _historyResponse = res;
      _loadingHistory = false;
    });
  }

  String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year} à ${two(parsed.hour)}:${two(parsed.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthSessionProvider>();
    final sigProv = context.watch<SignalementsProvider>();
    final sig = _findSignalement(sigProv);

    if (sig == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Détail du signalement')),
        body: EmptyStateView(
          icon: Icons.info_outline,
          title: 'Signalement introuvable',
          message: "Ce signalement a peut-être été supprimé ou n'est plus dans la liste chargée.",
          actionLabel: 'Retour',
          onAction: () => Navigator.pop(context),
        ),
      );
    }

    final item = sig;
    final bool isPending = item.isPendingOffline;
    final String effectiveStatus = SignalementLifecycle.normalize(
      _historyResponse?.hasError == false
          ? _historyResponse!.currentStatus
          : item.statut,
      isPendingOffline: isPending,
    );
    final String? effectiveRejectionReason =
        _historyResponse?.rejectionReason ?? item.rejectionReason;
    final bool isCreator = auth.isAuthenticated &&
        auth.userId != null &&
        auth.userId!.isNotEmpty &&
        auth.userId == item.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail du signalement'),
        actions: [
          if (!isPending)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Actualiser le suivi',
              onPressed: _loadingHistory ? null : () => _loadHistory(refreshDetail: true),
            ),
          if (isCreator)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Supprimer mon signalement',
              onPressed: () => _confirmDelete(context, item.id),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadHistory(refreshDetail: true),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                // Statut, Urgence & Service
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusPill(
                      label: SignalementLifecycle.label(effectiveStatus),
                      color: SignalementLifecycle.color(effectiveStatus),
                      icon: SignalementLifecycle.icon(effectiveStatus),
                    ),
                    A4UrgenceBadge(urgence: item.urgence),
                    A5ServiceBadge(service: item.serviceCompetent),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Titre & dates
                Text(
                  item.titre,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Publié le ${_formatDate(item.dateCreation)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                          ),
                        ),
                      ],
                    ),
                    if (item.updatedAt != null &&
                        item.updatedAt!.isNotEmpty &&
                        item.updatedAt != item.dateCreation)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.update_rounded,
                            size: 15,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Mis à jour le ${_formatDate(item.updatedAt!)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

                if (item.allPhotos.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppSurfaceCard(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: AppPhotoGallery(photos: item.allPhotos, height: 220),
                  ),
                ],

                if (item.resolutionPhotoUrl != null &&
                    item.resolutionPhotoUrl!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(
                          title: 'Preuve de résolution',
                          subtitle: 'Photo après intervention',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppPhotoGallery(
                          photos: [item.resolutionPhotoUrl!],
                          height: 190,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),
                SignalementTimeline(
                  currentStatus: effectiveStatus,
                  isPendingOffline: isPending,
                  isLoading: _loadingHistory && _historyResponse == null,
                  history: _historyResponse?.history ?? const [],
                  rejectionReason: effectiveRejectionReason,
                  isLegacyWithoutHistory: _historyResponse?.isLegacyWithoutHistory ?? false,
                  errorMessage: _historyResponse?.errorMessage,
                  isOfflineError: _historyResponse?.isOffline ?? false,
                  onRetry: () => _loadHistory(refreshDetail: true),
                ),

                const SizedBox(height: AppSpacing.md),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Description'),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        item.description,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),
                AppSurfaceCard(
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(Icons.location_on_outlined, color: AppColors.teal),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Localisation GPS',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.latitude.toStringAsFixed(5)}, ${item.longitude.toStringAsFixed(5)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        label: item.type.toUpperCase(),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Soutien citoyen',
                        subtitle: 'Une réaction unique par utilisateur',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      A2ReactionBar(
                        jaime: item.reactionsJaime,
                        naimePas: item.reactionsNaimePas,
                        insister: item.reactionsInsister,
                        userReaction: item.userReaction,
                        onReact: (reactionKey) {
                          if (!auth.isAuthenticated) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Connectez-vous pour réagir à un signalement.'),
                                action: SnackBarAction(
                                  label: 'Connexion',
                                  onPressed: () => VisitorGuard.navigateToLogin(context),
                                ),
                              ),
                            );
                            return;
                          }
                          sigProv.reactToSignalement(
                            id: item.id,
                            reaction: reactionKey,
                            token: auth.token!,
                          );
                        },
                      ),
                    ],
                  ),
                ),

                if (isCreator) ...[
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: () => _confirmDelete(context, item.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Supprimer ce signalement'),
                  ),
                ] else if (auth.isAuthenticated && item.userId.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            await P7ApiService(token: auth.token).requestConversation(
                              item.userId,
                              signalementId: item.id,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Demande de conversation envoyée à l\'auteur.')),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                        icon: const Icon(Icons.forum_outlined, size: 18),
                        label: const Text('Contacter l\'auteur'),
                      ),
                      TextButton.icon(
                        onPressed: () => showReportUserDialog(context, item.userId, 'cet utilisateur'),
                        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        label: const Text('Signaler l\'auteur'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Text('Supprimer ce signalement ?'),
        content: const Text(
          'Cette action est définitive. Seul le créateur peut supprimer son signalement.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              final auth = context.read<AuthSessionProvider>();
              final sigProv = context.read<SignalementsProvider>();
              Navigator.pop(ctx);
              final ok = await sigProv.deleteSignalement(
                id: id,
                token: auth.token ?? '',
              );
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Signalement supprimé.' : 'Échec de la suppression.'),
                  backgroundColor: ok ? AppColors.success : AppColors.danger,
                ),
              );
              if (ok) navigator.pop();
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}
