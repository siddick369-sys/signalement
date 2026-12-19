// =============================================================
//  P2 — ÉCRAN DÉTAIL DE MODÉRATION (Transitions & Rejet motivé)
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core_20_sur_20/advanced_a2_a4_a5.dart';
import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../models/signalement.dart';
import '../../models/signalement_lifecycle.dart';
import '../../providers/signalements_provider.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_photo_gallery.dart';
import '../../widgets/signalement_timeline.dart';
import '../../widgets/ui_components.dart';

class ModerationDetailScreen extends StatefulWidget {
  const ModerationDetailScreen({super.key, required this.signalement});

  final Signalement signalement;

  @override
  State<ModerationDetailScreen> createState() => _ModerationDetailScreenState();
}

class _ModerationDetailScreenState extends State<ModerationDetailScreen> {
  late Signalement _sig;
  SignalementHistoryResponse? _history;
  bool _loadingHistory = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _sig = widget.signalement;
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant ModerationDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signalement.id != widget.signalement.id ||
        oldWidget.signalement.statut != widget.signalement.statut) {
      _sig = widget.signalement;
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    final auth = context.read<AuthSessionProvider>();
    final res = await context.read<SignalementsProvider>().fetchSignalementHistory(
          _sig.id,
          token: auth.token,
          fallbackStatus: SignalementLifecycle.normalize(_sig.statut),
        );
    if (!mounted) return;
    setState(() {
      _history = res;
      _loadingHistory = false;
    });
  }

  List<String> _allowedNextStatuses(String current) {
    switch (SignalementLifecycle.normalize(current)) {
      case SignalementLifecycle.received:
        return [SignalementLifecycle.underReview, SignalementLifecycle.rejected];
      case SignalementLifecycle.underReview:
        return [SignalementLifecycle.inProgress, SignalementLifecycle.rejected];
      case SignalementLifecycle.inProgress:
        return [SignalementLifecycle.resolved];
      default:
        return const [];
    }
  }

  Future<void> _applyTransition(String targetStatus) async {
    String? reason;
    String? comment;
    String? resolutionPhotoUrl;

    if (targetStatus == SignalementLifecycle.rejected) {
      final ctrl = TextEditingController();
      final confirmed = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Rejeter ce signalement'),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Motif du rejet (obligatoire, min. 5 car.)',
              hintText: 'Ex. Doublon déjà signalé sur ce secteur...',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Confirmer le rejet'),
            ),
          ],
        ),
      );
      if (confirmed == null) return;
      if (confirmed.length < 5) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le motif de rejet doit contenir au moins 5 caractères.'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }
      reason = confirmed;
    } else {
      final commentCtrl = TextEditingController();
      final photoCtrl = TextEditingController();
      final isResolvedTarget = targetStatus == SignalementLifecycle.resolved;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Passer à « ${SignalementLifecycle.label(targetStatus)} » ?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: commentCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Commentaire (optionnel)',
                ),
              ),
              if (isResolvedTarget) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: photoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'URL photo après résolution (optionnel)',
                    hintText: 'https://... ou /api/media/...',
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      comment = commentCtrl.text.trim();
      if (isResolvedTarget && photoCtrl.text.trim().isNotEmpty) {
        resolutionPhotoUrl = photoCtrl.text.trim();
      }
    }

    if (!mounted) return;
    setState(() => _submitting = true);
    final auth = context.read<AuthSessionProvider>();
    final result = await AdminService.updateStatus(
      token: auth.token ?? '',
      signalementId: _sig.id,
      newStatus: targetStatus,
      comment: comment,
      reason: reason,
      resolutionPhotoUrl: resolutionPhotoUrl,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (result.ok && result.updatedSignalement != null) {
      setState(() => _sig = result.updatedSignalement!);
      await _loadHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Statut mis à jour.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.statusCode == 409
                ? 'Conflit : ${result.message ?? 'Le dossier a déjà été modifié.'}'
                : (result.message ?? 'Erreur lors de la mise à jour.'),
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      await _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentStatus = SignalementLifecycle.normalize(_sig.statut);
    final nextActions = _allowedNextStatuses(currentStatus);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modération du dossier'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadingHistory ? null : _loadHistory,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    label: SignalementLifecycle.label(currentStatus),
                    color: SignalementLifecycle.color(currentStatus),
                    icon: SignalementLifecycle.icon(currentStatus),
                  ),
                  A4UrgenceBadge(urgence: _sig.urgence),
                  A5ServiceBadge(service: _sig.serviceCompetent),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _sig.titre,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_sig.allPhotos.isNotEmpty) ...[
                AppSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: AppPhotoGallery(photos: _sig.allPhotos, height: 200),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(title: 'Description'),
                    const SizedBox(height: AppSpacing.sm),
                    Text(_sig.description),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (nextActions.isNotEmpty) ...[
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Actions de traitement',
                        subtitle: 'Transitions contrôlées côté serveur',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: nextActions.map((target) {
                          final isReject = target == SignalementLifecycle.rejected;
                          return ElevatedButton.icon(
                            onPressed: _submitting ? null : () => _applyTransition(target),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isReject
                                  ? AppColors.danger
                                  : SignalementLifecycle.color(target),
                            ),
                            icon: Icon(SignalementLifecycle.icon(target), size: 18),
                            label: Text(
                              isReject
                                  ? 'Rejeter'
                                  : 'Passer à : ${SignalementLifecycle.label(target)}',
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SignalementTimeline(
                currentStatus: currentStatus,
                isLoading: _loadingHistory && _history == null,
                history: _history?.history ?? const [],
                rejectionReason: _history?.rejectionReason ?? _sig.rejectionReason,
                isLegacyWithoutHistory: _history?.isLegacyWithoutHistory ?? false,
                errorMessage: _history?.errorMessage,
                isOfflineError: _history?.isOffline ?? false,
                onRetry: _loadHistory,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
