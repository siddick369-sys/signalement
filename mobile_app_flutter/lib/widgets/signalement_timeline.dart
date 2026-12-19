// =============================================================
//  WIDGET TIMELINE DU CYCLE DE VIE D'UN SIGNALEMENT (P1)
//  Distingue clairement : hors-ligne, étapes terminées, actuelle,
//  futures, rejet avec motif, dossier historique sans trace.
// =============================================================
import 'package:flutter/material.dart';
import '../models/signalement_lifecycle.dart';
import '../theme/app_theme.dart';
import 'ui_components.dart';

class SignalementTimeline extends StatelessWidget {
  const SignalementTimeline({
    super.key,
    required this.currentStatus,
    this.isPendingOffline = false,
    this.isLoading = false,
    this.history = const [],
    this.rejectionReason,
    this.isLegacyWithoutHistory = false,
    this.errorMessage,
    this.isOfflineError = false,
    this.onRetry,
  });

  final String currentStatus;
  final bool isPendingOffline;
  final bool isLoading;
  final List<SignalementStatusHistoryEntry> history;
  final String? rejectionReason;
  final bool isLegacyWithoutHistory;
  final String? errorMessage;
  final bool isOfflineError;
  final VoidCallback? onRetry;

  String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year} à ${two(parsed.hour)}:${two(parsed.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalizedCurrent =
        SignalementLifecycle.normalize(currentStatus, isPendingOffline: isPendingOffline);

    if (isPendingOffline) {
      return AppSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Suivi du dossier',
              subtitle: 'État de transmission local',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.schedule_send_rounded, color: AppColors.warning, size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "En attente d'envoi au serveur",
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Ce signalement est sauvegardé dans la file locale hors ligne. Il sera marqué « Reçu » uniquement après acceptation par le serveur.",
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Index des entrées réelles par statut
    final Map<String, SignalementStatusHistoryEntry> byStatus = {};
    for (final entry in history) {
      byStatus[entry.newStatus] = entry;
    }

    final bool isRejected = normalizedCurrent == SignalementLifecycle.rejected;
    final int currentLinearIndex = SignalementLifecycle.linearSteps.indexOf(normalizedCurrent);

    // Construction de la liste d'étapes affichées
    final List<String> steps = isRejected
        ? [
            SignalementLifecycle.received,
            if (byStatus.containsKey(SignalementLifecycle.underReview))
              SignalementLifecycle.underReview,
            SignalementLifecycle.rejected,
          ]
        : SignalementLifecycle.linearSteps;

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Suivi du dossier',
            subtitle: isRejected
                ? 'Ce signalement a été clôturé'
                : 'Progression du traitement',
            trailing: StatusPill(
              label: SignalementLifecycle.label(normalizedCurrent),
              color: SignalementLifecycle.color(normalizedCurrent),
              icon: SignalementLifecycle.icon(normalizedCurrent),
            ),
          ),
          if (isRejected && rejectionReason != null && rejectionReason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.danger, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Motif du rejet',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rejectionReason!.trim(),
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Chargement de l\'historique...'),
                ],
              ),
            )
          else ...[
            for (int i = 0; i < steps.length; i++)
              _buildStepTile(
                context,
                stepStatus: steps[i],
                entry: byStatus[steps[i]],
                isLast: i == steps.length - 1,
                isCurrent: steps[i] == normalizedCurrent,
                isDone: isRejected
                    ? true
                    : (byStatus.containsKey(steps[i]) ||
                        (currentLinearIndex != -1 && i <= currentLinearIndex)),
              ),
            if (errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: (isOfflineError ? AppColors.warning : AppColors.danger)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      isOfflineError ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                      size: 16,
                      color: isOfflineError ? AppColors.warning : AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    if (onRetry != null)
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Réessayer'),
                      ),
                  ],
                ),
              ),
            ] else if (isLegacyWithoutHistory && history.isEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Dossier antérieur au suivi détaillé : aucun historique de transition antérieur n\'est disponible.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStepTile(
    BuildContext context, {
    required String stepStatus,
    required SignalementStatusHistoryEntry? entry,
    required bool isLast,
    required bool isCurrent,
    required bool isDone,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final stepColor = SignalementLifecycle.color(stepStatus);
    final dotColor = isDone
        ? stepColor
        : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
    final lineColor = isDone
        ? stepColor.withValues(alpha: 0.4)
        : (isDark ? AppColors.darkBorder : AppColors.lightBorder);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: isCurrent ? 24 : 18,
                  height: isCurrent ? 24 : 18,
                  decoration: BoxDecoration(
                    color: isDone ? dotColor.withValues(alpha: isCurrent ? 0.2 : 0.14) : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dotColor,
                      width: isCurrent ? 2.2 : 1.6,
                    ),
                  ),
                  child: isDone
                      ? Icon(
                          stepStatus == SignalementLifecycle.rejected
                              ? Icons.close_rounded
                              : Icons.check_rounded,
                          size: isCurrent ? 14 : 11,
                          color: stepColor,
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: lineColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SignalementLifecycle.label(stepStatus),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: isCurrent ? FontWeight.w800 : (isDone ? FontWeight.w700 : FontWeight.w500),
                      color: isDone
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry?.comment?.isNotEmpty == true
                        ? entry!.comment!
                        : (isDone
                            ? SignalementLifecycle.shortDescription(stepStatus)
                            : 'Étape à venir'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDone
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.72)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.42),
                      height: 1.35,
                    ),
                  ),
                  if (entry != null && entry.createdAt.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      _formatDate(entry.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: stepColor.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
