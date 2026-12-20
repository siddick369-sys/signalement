// Tests unitaires et widgets — Release Candidate Signalement Urbain (RSI 2)
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:signalement_urbain/main.dart';
import 'package:signalement_urbain/models/signalement.dart';
import 'package:signalement_urbain/providers/signalements_provider.dart';
import 'package:signalement_urbain/theme/theme_provider.dart';
import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/core_20_sur_20/advanced_a2_a4_a5.dart';
import 'package:signalement_urbain/core_20_sur_20/b2_sqlite_db.dart';
import 'package:signalement_urbain/core_20_sur_20/b8_offline_queue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  Widget buildAppWithProviders() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthSessionProvider()),
        ChangeNotifierProvider(create: (_) => SignalementsProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const SignalementApp(),
    );
  }

  testWidgets('App launches with MultiProvider and shows 2 navigation destinations (Liste, Carte)',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildAppWithProviders());
    await tester.pump();

    expect(find.byType(SignalementApp), findsOneWidget);
    expect(find.text('Liste'), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);
    expect(find.text('Démo RSI 2'), findsNothing);
    expect(find.text('Créer un signalement'), findsOneWidget);
  });

  test('AuthSessionProvider stores token for 3600s and clears on logout', () async {
    final auth = AuthSessionProvider();
    expect(auth.isAuthenticated, isFalse);

    await auth.storeToken(
      token: 'jwt-test-token-1234567890',
      username: 'demo',
      jti: 'jti-001',
      expiresIn: 3600,
      userId: 'demo-user-id-001',
    );
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isExpired, isFalse);
    expect(auth.timeRemaining.inSeconds, greaterThan(3500));

    await auth.logout(null);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.token, isNull);
  });

  test('SignalementsProvider deduplicates and adds created signalement in real time', () {
    final provider = SignalementsProvider();
    const s1 = Signalement(
      id: 'sig-1',
      type: 'voirie',
      titre: 'Trou Baladji',
      description: 'Description',
      latitude: 7.32765,
      longitude: 13.58472,
      dateCreation: '2026-12-18T10:00:00Z',
      userId: 'u1',
      urgence: 'critique',
      serviceCompetent: 'Mairie',
    );

    provider.addCreatedSignalement(s1);
    provider.addCreatedSignalement(s1); // doublon volontaire
    expect(provider.items.length, 1);
    expect(provider.items.first.titre, 'Trou Baladji');
  });

  test('B8OfflineQueue enqueue and B2SqliteDb pending tracking', () async {
    B2SqliteDb.useMemoryFallback = true;
    await B8OfflineQueue.enqueue({
      'id': 'offline-test-1',
      'type': 'voirie',
      'titre': 'Signalement hors-ligne',
      'description': 'Test B8',
      'latitude': 7.32,
      'longitude': 13.58,
      'urgence': 'moyen',
    });

    final pending = await B2SqliteDb.getPendingSync();
    expect(pending.any((e) => e['id'] == 'offline-test-1'), isTrue);

    await B2SqliteDb.markSynced('offline-test-1');
    final pendingAfter = await B2SqliteDb.getPendingSync();
    expect(pendingAfter.any((e) => e['id'] == 'offline-test-1'), isFalse);

    await B2SqliteDb.delete('offline-test-1');
  });

  testWidgets('A2ReactionBar, A4UrgenceBadge and A5ServiceBadge render without regression',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              A4UrgenceBadge(urgence: 'critique'),
              A5ServiceBadge(service: 'Police'),
              A2ReactionBar(jaime: 5, naimePas: 1, insister: 3, userReaction: 'jaime'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('CRITIQUE'), findsOneWidget);
    expect(find.text('Police'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
}
