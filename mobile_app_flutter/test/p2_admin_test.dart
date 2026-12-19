import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/models/signalement.dart';
import 'package:signalement_urbain/providers/signalements_provider.dart';
import 'package:signalement_urbain/screens/admin/moderation_detail_screen.dart';
import 'package:signalement_urbain/services/admin_service.dart';
import 'package:signalement_urbain/theme/app_theme.dart';

void main() {
  test('AuthSessionProvider defaults to citizen role (least privilege)', () {
    final auth = AuthSessionProvider();
    expect(auth.role, 'citizen');
    expect(auth.isAdmin, isFalse);
    expect(auth.isModeratorOrAdmin, isFalse);
  });

  test('AdminStats.fromJson parses real server aggregates', () {
    final stats = AdminStats.fromJson({
      'total': 12,
      'by_status': {
        'RECEIVED': 4,
        'UNDER_REVIEW': 3,
        'IN_PROGRESS': 2,
        'RESOLVED': 2,
        'REJECTED': 1,
      },
      'by_urgence': {'faible': 5, 'moyen': 4, 'critique': 3},
      'urgent_open': 2,
    });
    expect(stats.total, 12);
    expect(stats.byStatus['IN_PROGRESS'], 2);
    expect(stats.urgentOpen, 2);
  });

  test('AdminUserSummary.fromJson normalizes role', () {
    final user = AdminUserSummary.fromJson({
      'id': 'u-1',
      'username': 'mod_test',
      'role': 'MODERATOR',
      'created_at': '2026-12-19T10:00:00Z',
    });
    expect(user.role, 'moderator');
  });

  testWidgets('ModerationDetailScreen shows valid actions for RECEIVED and none for RESOLVED', (tester) async {
    const received = Signalement(
      id: 'sig-p2-1',
      type: 'voirie',
      titre: 'Test modération',
      description: 'Route endommagée',
      latitude: 7.32,
      longitude: 13.58,
      statut: 'RECEIVED',
      dateCreation: '2026-12-19T10:00:00Z',
      userId: 'u-1',
    );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthSessionProvider()),
            ChangeNotifierProvider(create: (_) => SignalementsProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ModerationDetailScreen(signalement: received),
          ),
        ),
      );
    await tester.pump();
    expect(find.text("Passer à : En cours d'examen"), findsOneWidget);
    expect(find.text('Rejeter'), findsOneWidget);

    final resolved = received.copyWith(statut: 'RESOLVED');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthSessionProvider()),
          ChangeNotifierProvider(create: (_) => SignalementsProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: ModerationDetailScreen(signalement: resolved),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Actions de traitement'), findsNothing);
  });
}
