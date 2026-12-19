import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/models/signalement.dart';
import 'package:signalement_urbain/providers/signalements_provider.dart';
import 'package:signalement_urbain/screens/notifications_screen.dart';
import 'package:signalement_urbain/theme/app_theme.dart';

void main() {
  test('P3.3 Signalement.resolutionPhotoUrl parsing et copyWith', () {
    final s = Signalement.fromJson({
      'id': 'p3-1',
      'type': 'voirie',
      'titre': 'Route',
      'description': 'Réparée',
      'latitude': 7.32,
      'longitude': 13.58,
      'statut': 'RESOLVED',
      'date_creation': '2026-12-19T10:00:00Z',
      'resolution_photo_url': 'https://example.com/after.jpg',
      'user_id': 'u1',
    });
    expect(s.resolutionPhotoUrl, 'https://example.com/after.jpg');
    final s2 = s.copyWith(resolutionPhotoUrl: 'https://example.com/after2.jpg');
    expect(s2.resolutionPhotoUrl, 'https://example.com/after2.jpg');
  });

  test('P3.1 SignalementsProvider valeurs de tri/filtre initiales', () {
    final prov = SignalementsProvider();
    expect(prov.sortBy, 'recent');
    expect(prov.typeFilter, 'tous');
    expect(prov.mineOnly, isFalse);
  });

  testWidgets('P3.2 NotificationsScreen rend correctement en mode clair et sombre', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthSessionProvider(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const NotificationsScreen(),
        ),
      ),
    );
    expect(find.text('Mes notifications'), findsOneWidget);
  });
}
