# P7_RENDER_COMPATIBILITY — Compatibilité Render Free & Limites

- **Rate limiting (`security_utils.py`) :** fenêtre glissante en mémoire (`SlidingWindowRateLimiter`), zéro dépendance Redis payante, nettoyage opportuniste des clés expirées au-delà de `4096` entrées. **Limite :** l'état est local au processus et remis à zéro lors d'un redémarrage ou d'un scale horizontal.
- **Chat (`chat_detail_screen.dart`) :** polling contrôlé (`10s`) **uniquement** lorsque l'écran de conversation est ouvert, arrêté automatiquement dans `dispose()`. Évite les WebSockets fragiles sur Render Free et le polling global en arrière-plan.
- **Cache local Flutter (`LocalCacheService`) :** cache mémoire LRU borné à `150` entrées avec TTL et déduplication des requêtes GET simultanées, vidé lors de la déconnexion.
- **Timeouts clients :** relevés à `20s` (REST) et `45s` (multipart) pour absorber le réveil Render Free (~25–50s après inactivité).
- **Aucun ping artificiel ajouté.**
- **Évolution recommandée si fort trafic :** Render Starter (sans sleep), Redis managé pour rate limiting distribué, et service FCM complet avec rafraîchissement OAuth2 automatique de `FCM_ACCESS_TOKEN`.
