# 06 — RAPPORT DE NON-RÉGRESSION

**Date :** 18 décembre 2026

---

## 1. Préservation de l'architecture et des fonctionnalités

- **12 microservices RSI 2 :** conservés dans `backend_api/microservices_rsi2/` et `mobile_app_flutter/lib/microservices_rsi2_client/`.
- **Fonctionnalités de base B1 à B8 :**
  - `B1CreateForm` utilise toujours `AuthorizedHttpClient` (désormais adossé à `SecureHttp` HTTPS).
  - `B2SqliteDb` et `B8OfflineQueue` préservés (testés via `widget_test.dart`, + synchronisation HTTPS dans `b8_offline_queue.dart`).
  - `B3/B6` (`SignalementsProvider`, `AppPhotoGallery`) préservés et adaptés au chargement HTTPS des images `/uploads/`.
  - `B4` (mode visiteur, login, register, suppression réservée au créateur, logout) préservé et renforcé par `SecureSessionStorage` + `/auth/me`.
  - `B5` (REST JSON) basculé sur HTTPS strict.
  - `B7` (`OsmMapPage`, 2 onglets `Liste` / `Carte`) préservé (vérifié par `widget_test.dart`).
- **Fonctionnalités avancées A2, A4, A5 :**
  - `A2ReactionBar`, `A4UrgenceBadge` et `A5ServiceBadge` vérifiés par `widget_test.dart` (PASS).

---

## 2. Comparaison avec le Release Candidate précédent

| Indicateur | RC Précédent | RC Sécurisé (RSI 1 + RSI 3) |
|---|---|---|
| `flutter analyze` | 0 err, 0 warn, 22 infos | 0 err, 0 warn, 22 infos |
| `flutter test` | 5/5 PASS | **16/16 PASS** |
| Backend HTTPS (`test_rsi1_https.py`) | Non testé (HTTP uniquement) | **10/10 PASS** |
| Persistance JWT après redémarrage | RAM uniquement (perdue au kill) | Android Keystore (`flutter_secure_storage`) |
| Trafic réseau Flutter <-> Flask | HTTP en clair (`cleartext`) | HTTPS/TLS strict (`local_ca.pem`, `usesCleartextTraffic=false`) |
