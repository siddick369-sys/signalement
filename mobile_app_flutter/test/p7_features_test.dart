import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:signalement_urbain/microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import 'package:signalement_urbain/screens/chat/conversations_screen.dart';
import 'package:signalement_urbain/services/local_cache_service.dart';
import 'package:signalement_urbain/theme/theme_provider.dart';

void main() {
  test('LocalCacheService supports get/set, TTL, invalidation and LRU eviction', () async {
    final cache = LocalCacheService.instance;
    cache.clear();
    cache.hits = 0;
    cache.misses = 0;
    cache.evictions = 0;

    cache.set('a', 'val_a', ttl: const Duration(seconds: 5));
    expect(cache.get<String>('a'), 'val_a');
    expect(cache.hits, 1);

    cache.set('exp', 'gone', ttl: const Duration(milliseconds: 20));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cache.get<String>('exp'), isNull);

    cache.set('sig:1', 'one');
    cache.set('sig:2', 'two');
    cache.invalidatePrefix('sig:');
    expect(cache.get<String>('sig:1'), isNull);
    expect(cache.get<String>('sig:2'), isNull);

    cache.clear();
    for (int i = 0; i < LocalCacheService.maxEntries + 10; i++) {
      cache.set('k$i', i);
    }
    expect(cache.entryCount, LocalCacheService.maxEntries);
    expect(cache.evictions, 10);
    cache.clear();
  });

  test('ThemeProvider switches cleanly between light, dark and system', () async {
    final prov = ThemeProvider();
    expect(prov.themeMode, ThemeMode.system);
    expect(prov.currentLabel, 'Système');

    await prov.setThemeMode(ThemeMode.dark);
    expect(prov.themeMode, ThemeMode.dark);
    expect(prov.currentLabel, 'Sombre');

    await prov.setThemeMode(ThemeMode.light);
    expect(prov.themeMode, ThemeMode.light);
    expect(prov.currentLabel, 'Clair');
  });

  testWidgets('ConversationsScreen prompts unauthenticated users cleanly', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthSessionProvider(),
        child: const MaterialApp(home: ConversationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Messagerie indisponible'), findsOneWidget);
  });
}
