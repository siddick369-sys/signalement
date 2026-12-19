import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/models/signalement.dart';
import 'package:signalement_urbain/screens/admin/moderation_dashboard_screen.dart';
import 'package:signalement_urbain/services/admin_service.dart';
import 'package:signalement_urbain/theme/app_theme.dart';

Signalement _fakeSig(int idx) => Signalement(
      id: 'sig-$idx',
      type: 'voirie',
      titre: 'Dossier #$idx',
      description: 'Desc $idx',
      latitude: 7.32,
      longitude: 13.58,
      statut: 'RECEIVED',
      dateCreation: '2026-12-19T10:00:00Z',
      userId: 'u1',
    );

void main() {
  Widget buildHost(ModerationDashboardScreen child) {
    return ChangeNotifierProvider(
      create: (_) => AuthSessionProvider(),
      child: MaterialApp(theme: AppTheme.light, home: child),
    );
  }

  testWidgets('P4-R3 pagination: page 1, Charger plus, déduplication, fin de liste et filtre', (tester) async {
    final List<int> requestedPages = [];
    String lastStatus = '';

    Future<({List<Signalement> items, int total, int statusCode})> mockList({
      required String token,
      int page = 1,
      int perPage = 20,
      String status = '',
      String type = '',
      String urgence = '',
      String query = '',
    }) async {
      requestedPages.add(page);
      lastStatus = status;
      if (status == 'RESOLVED') {
        return (items: [_fakeSig(99)], total: 1, statusCode: 200);
      }
      if (page == 1) {
        return (items: List.generate(20, (i) => _fakeSig(i + 1)), total: 22, statusCode: 200);
      }
      // Inclut un doublon sig-20 + 2 nouveaux sig-21, sig-22
      return (items: [_fakeSig(20), _fakeSig(21), _fakeSig(22)], total: 22, statusCode: 200);
    }

    await tester.pumpWidget(buildHost(ModerationDashboardScreen(
      statsFetcher: (_) async => const AdminStats(
        total: 22,
        byStatus: {'RECEIVED': 22},
        byUrgence: {'faible': 22},
        urgentOpen: 0,
      ),
      listFetcher: mockList,
    )));
    await tester.pumpAndSettle();

    expect(find.text('Dossiers (20 / 22)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Charger plus (20/22)'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Charger plus (20/22)'), findsOneWidget);
    await tester.tap(find.text('Charger plus (20/22)'));
    await tester.pumpAndSettle();

    expect(requestedPages, [1, 2]);
    await tester.scrollUntilVisible(
      find.text('Fin des résultats (22)'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Fin des résultats (22)'), findsOneWidget);

    // Remonter pour vérifier le compteur et changer de filtre (réinitialise à page 1)
    await tester.scrollUntilVisible(
      find.text('Dossiers (22 / 22)'),
      -400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Dossiers (22 / 22)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Résolus'),
      -400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Résolus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Résolus'));
    await tester.pumpAndSettle();

    expect(lastStatus, 'RESOLVED');
    expect(requestedPages.last, 1);
    expect(find.text('Dossiers (1 / 1)'), findsOneWidget);
  });

  testWidgets('P4-R3 erreur réseau page 2 préserve page 1 et empêche appels concurrents', (tester) async {
    int page2Calls = 0;
    final completer = Completer<({List<Signalement> items, int total, int statusCode})>();

    Future<({List<Signalement> items, int total, int statusCode})> mockList({
      required String token,
      int page = 1,
      int perPage = 20,
      String status = '',
      String type = '',
      String urgence = '',
      String query = '',
    }) {
      if (page == 1) {
        return Future.value((
          items: List.generate(20, (i) => _fakeSig(i + 1)),
          total: 25,
          statusCode: 200,
        ));
      }
      page2Calls++;
      return completer.future;
    }

    await tester.pumpWidget(buildHost(ModerationDashboardScreen(
      statsFetcher: (_) async => null,
      listFetcher: mockList,
    )));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Charger plus (20/25)'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Charger plus (20/25)'));
    await tester.pump();
    // Second tap pendant le chargement -> ignoré
    await tester.tap(find.text('Chargement...'));
    await tester.pump();
    expect(page2Calls, 1);

    completer.completeError(Exception('network down'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Erreur réseau'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Dossiers (20 / 25)'),
      -400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Dossiers (20 / 25)'), findsOneWidget);
  });
}
