// =============================================================
//  MODÈLE & PRÉSENTATION DU CYCLE DE VIE DES SIGNALEMENTS (P1)
// =============================================================
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SignalementStatusHistoryEntry {
  const SignalementStatusHistoryEntry({
    required this.id,
    required this.signalementId,
    this.previousStatus,
    this.previousStatusLabel,
    required this.newStatus,
    required this.newStatusLabel,
    this.comment,
    this.reason,
    this.changedByRole = 'service',
    required this.createdAt,
  });

  final String id;
  final String signalementId;
  final String? previousStatus;
  final String? previousStatusLabel;
  final String newStatus;
  final String newStatusLabel;
  final String? comment;
  final String? reason;
  final String changedByRole;
  final String createdAt;

  factory SignalementStatusHistoryEntry.fromJson(Map<String, dynamic> json) {
    final newStatus = SignalementLifecycle.normalize(json['new_status']?.toString());
    final prevRaw = json['previous_status']?.toString();
    final prevStatus = (prevRaw != null && prevRaw.isNotEmpty)
        ? SignalementLifecycle.normalize(prevRaw)
        : null;
    return SignalementStatusHistoryEntry(
      id: json['id']?.toString() ?? '',
      signalementId: json['signalement_id']?.toString() ?? '',
      previousStatus: prevStatus,
      previousStatusLabel: json['previous_status_label']?.toString() ??
          (prevStatus != null ? SignalementLifecycle.label(prevStatus) : null),
      newStatus: newStatus,
      newStatusLabel: json['new_status_label']?.toString() ??
          SignalementLifecycle.label(newStatus),
      comment: json['comment']?.toString(),
      reason: json['reason']?.toString(),
      changedByRole: json['changed_by_role']?.toString() ?? 'service',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class SignalementHistoryResponse {
  const SignalementHistoryResponse({
    required this.history,
    required this.currentStatus,
    this.rejectionReason,
    this.isLegacyWithoutHistory = false,
    this.total = 0,
    this.errorMessage,
    this.isOffline = false,
    this.isNotFound = false,
  });

  final List<SignalementStatusHistoryEntry> history;
  final String currentStatus;
  final String? rejectionReason;
  final bool isLegacyWithoutHistory;
  final int total;
  final String? errorMessage;
  final bool isOffline;
  final bool isNotFound;

  bool get hasError => errorMessage != null;
}

class SignalementLifecycle {
  static const String pendingOffline = 'PENDING_OFFLINE';
  static const String received = 'RECEIVED';
  static const String underReview = 'UNDER_REVIEW';
  static const String inProgress = 'IN_PROGRESS';
  static const String resolved = 'RESOLVED';
  static const String rejected = 'REJECTED';

  static const List<String> linearSteps = [
    received,
    underReview,
    inProgress,
    resolved,
  ];

  static String normalize(String? raw, {bool isPendingOffline = false}) {
    if (isPendingOffline) return pendingOffline;
    if (raw == null || raw.trim().isEmpty) return received;
    final cleaned = raw.trim();
    final upper = cleaned.toUpperCase();
    if (upper == pendingOffline ||
        cleaned.toLowerCase() == 'en_attente' ||
        cleaned.toLowerCase() == 'pending_offline') {
      return pendingOffline;
    }
    if (upper == received ||
        cleaned.toLowerCase() == 'ouvert' ||
        cleaned.toLowerCase() == 'open' ||
        cleaned.toLowerCase() == 'recu' ||
        cleaned.toLowerCase() == 'reçu') {
      return received;
    }
    if (upper == underReview) return underReview;
    if (upper == inProgress) return inProgress;
    if (upper == resolved) return resolved;
    if (upper == rejected) return rejected;
    return received;
  }

  static String label(String raw, {bool isPendingOffline = false}) {
    switch (normalize(raw, isPendingOffline: isPendingOffline)) {
      case pendingOffline:
        return "En attente d'envoi";
      case underReview:
        return "En cours d'examen";
      case inProgress:
        return 'En cours de traitement';
      case resolved:
        return 'Résolu';
      case rejected:
        return 'Rejeté';
      case received:
      default:
        return 'Reçu';
    }
  }

  static String shortDescription(String status) {
    switch (normalize(status)) {
      case pendingOffline:
        return "Sauvegardé localement. Non encore reçu par le serveur.";
      case received:
        return 'Enregistré officiellement par le serveur.';
      case underReview:
        return "Analyse du dossier par le service compétent.";
      case inProgress:
        return "Intervention en cours sur le terrain.";
      case resolved:
        return 'Le problème signalé a été déclaré résolu.';
      case rejected:
        return "Le signalement n'a pas été retenu.";
      default:
        return '';
    }
  }

  static Color color(String raw, {bool isPendingOffline = false}) {
    switch (normalize(raw, isPendingOffline: isPendingOffline)) {
      case pendingOffline:
        return AppColors.warning;
      case received:
        return AppColors.info;
      case underReview:
        return const Color(0xFF7C3AED);
      case inProgress:
        return AppColors.primary;
      case resolved:
        return AppColors.success;
      case rejected:
        return AppColors.danger;
      default:
        return AppColors.info;
    }
  }

  static IconData icon(String raw, {bool isPendingOffline = false}) {
    switch (normalize(raw, isPendingOffline: isPendingOffline)) {
      case pendingOffline:
        return Icons.schedule_send_rounded;
      case received:
        return Icons.mark_email_read_rounded;
      case underReview:
        return Icons.manage_search_rounded;
      case inProgress:
        return Icons.engineering_rounded;
      case resolved:
        return Icons.verified_rounded;
      case rejected:
        return Icons.cancel_outlined;
      default:
        return Icons.track_changes_rounded;
    }
  }
}
