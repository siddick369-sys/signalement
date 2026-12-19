import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalement_urbain/core_20_sur_20/b2_sqlite_db.dart';
import 'package:signalement_urbain/models/signalement.dart';
import 'package:signalement_urbain/models/signalement_lifecycle.dart';
import 'package:signalement_urbain/theme/app_theme.dart';
import 'package:signalement_urbain/widgets/signalement_timeline.dart';

void main() {
  group('P1 — Cycle de vie (modèle & normalisation)', () {
    test('normalise ouvert -> RECEIVED et en_attente -> PENDING_OFFLINE', () {
      expect(SignalementLifecycle.normalize('ouvert'), SignalementLifecycle.received);
      expect(SignalementLifecycle.label('ouvert'), 'Reçu');
      expect(
        SignalementLifecycle.normalize('en_attente'),
        SignalementLifecycle.pendingOffline,
      );
      expect(
        SignalementLifecycle.label('RECEIVED', isPendingOffline: true),
        "En attente d'envoi",
      );
      expect(SignalementLifecycle.label('UNDER_REVIEW'), "En cours d'examen");
      expect(SignalementLifecycle.label('IN_PROGRESS'), 'En cours de traitement');
      expect(SignalementLifecycle.label('RESOLVED'), 'Résolu');
      expect(SignalementLifecycle.label('REJECTED'), 'Rejeté');
    });

    test('Signalement détecte correctement isPendingOffline', () {
      final offline = Signalement.fromJson({
        'id': 'offline-123',
        'type': 'voirie',
        'titre': 'Trou',
        'description': 'Route cassée',
        'latitude': 7.32,
        'longitude': 13.58,
        'statut': 'en_attente',
        'date_creation': '2026-12-18T10:00:00Z',
        'user_id': 'u1',
        'is_synced': 0,
      });
      expect(offline.isPendingOffline, isTrue);

      final synced = offline.copyWith(isSynced: true, statut: 'RECEIVED');
      expect(synced.isPendingOffline, isFalse);
    });

    test('B2SqliteDb.markSynced met à jour le statut hors ligne vers RECEIVED', () async {
      B2SqliteDb.useMemoryFallback = true;
      await B2SqliteDb.insert({
        'id': 'offline-p1-sync',
        'type': 'dechets',
        'titre': 'Ordures',
        'description': 'Tas d\'ordures',
        'statut': 'en_attente',
        'is_synced': 0,
        'date_creation': '2026-12-18T12:00:00Z',
      });
      await B2SqliteDb.markSynced('offline-p1-sync', serverStatus: 'RECEIVED');
      final pending = await B2SqliteDb.getPendingSync();
      expect(pending.where((e) => e['id'] == 'offline-p1-sync'), isEmpty);
      final all = await B2SqliteDb.getAll(page: 1, perPage: 20);
      final updated = all.firstWhere((e) => e.id == 'offline-p1-sync');
      expect(updated.statut, 'RECEIVED');
      expect(updated.isPendingOffline, isFalse);
    });
  });

  group('P1 — SignalementTimeline widget', () {
    Widget wrap(Widget child, {ThemeData? theme}) {
      return MaterialApp(
        theme: theme ?? AppTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );
    }

    testWidgets('affiche clairement le mode hors ligne', (tester) async {
      await tester.pumpWidget(wrap(
        const SignalementTimeline(
          currentStatus: 'en_attente',
          isPendingOffline: true,
        ),
      ));
      expect(find.text("En attente d'envoi au serveur"), findsOneWidget);
      expect(find.text('Reçu'), findsNothing);
    });

    testWidgets('affiche plusieurs événements réels et étapes futures', (tester) async {
      await tester.pumpWidget(wrap(
        const SignalementTimeline(
          currentStatus: 'UNDER_REVIEW',
          history: [
            SignalementStatusHistoryEntry(
              id: 'h1',
              signalementId: 's1',
              newStatus: 'RECEIVED',
              newStatusLabel: 'Reçu',
              comment: 'Signalement reçu par le serveur.',
              createdAt: '2026-12-18T09:00:00Z',
            ),
            SignalementStatusHistoryEntry(
              id: 'h2',
              signalementId: 's1',
              previousStatus: 'RECEIVED',
              newStatus: 'UNDER_REVIEW',
              newStatusLabel: "En cours d'examen",
              comment: 'Analyse en cours.',
              createdAt: '2026-12-18T10:30:00Z',
            ),
          ],
        ),
      ));
      expect(find.text('Analyse en cours.'), findsOneWidget);
      expect(find.text('Étape à venir'), findsNWidgets(2));
    });

    testWidgets('affiche le motif de rejet en mode sombre', (tester) async {
      await tester.pumpWidget(wrap(
        const SignalementTimeline(
          currentStatus: 'REJECTED',
          rejectionReason: 'Doublon déjà signalé.',
          history: [
            SignalementStatusHistoryEntry(
              id: 'h1',
              signalementId: 's2',
              newStatus: 'RECEIVED',
              newStatusLabel: 'Reçu',
              createdAt: '2026-12-18T09:00:00Z',
            ),
            SignalementStatusHistoryEntry(
              id: 'h2',
              signalementId: 's2',
              previousStatus: 'RECEIVED',
              newStatus: 'REJECTED',
              newStatusLabel: 'Rejeté',
              reason: 'Doublon déjà signalé.',
              createdAt: '2026-12-18T11:00:00Z',
            ),
          ],
        ),
        theme: AppTheme.dark,
      ));
      expect(find.text('Motif du rejet'), findsOneWidget);
      expect(find.text('Doublon déjà signalé.'), findsOneWidget);
    });

    testWidgets('affiche la mention honnête pour dossier historique vide', (tester) async {
      await tester.pumpWidget(wrap(
        const SignalementTimeline(
          currentStatus: 'RECEIVED',
          isLegacyWithoutHistory: true,
          history: [],
        ),
      ));
      expect(
        find.textContaining('Dossier antérieur au suivi détaillé'),
        findsOneWidget,
      );
    });

    testWidgets('affiche erreur réseau et bouton Réessayer', (tester) async {
      bool retried = false;
      await tester.pumpWidget(wrap(
        SignalementTimeline(
          currentStatus: 'RECEIVED',
          errorMessage: 'Mode hors ligne : historique temporairement indisponible.',
          isOfflineError: true,
          onRetry: () => retried = true,
        ),
      ));
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(retried, isTrue);
    });
  });
}
