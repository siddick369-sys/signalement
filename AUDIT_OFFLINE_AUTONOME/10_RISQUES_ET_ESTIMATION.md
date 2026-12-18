# 10 — ANALYSE DU TEMPS ET DES RISQUES

## 1. Volume et complexité
- **Fichiers à créer :** ~5 nouveaux services/repositories Dart (`LocalAuthService`, `LocalSignalementService`, `LocalMediaService`, `LocalReactionService`, `RoutingService`) + nouveaux tests.
- **Fichiers existants à adapter :** ~6–8 fichiers (`b2_sqlite_db.dart`, `signalements_provider.dart`, `auth_session_provider.dart`, `auth_http_client.dart`, `b1_create_form.dart`, `b8_offline_queue.dart`, `pubspec.yaml` si `path_provider`).
- **Tests à réécrire/compléter :** tests d'authentification locale, migration SQLite v3, transactions A2, et recette complète sur téléphone vierge.

## 2. Estimation par chantier (avec hypothèses)
*Hypothèse : un développeur expérimenté Flutter/SQLite connaissant déjà le dépôt, sans ajout de nouvelles dépendances complexes.*

| Chantier | Complexité | Effort estimé | Risque de régression |
|---|---|---|---|
| Schéma SQLite v3 + Seed + Migration non destructive | Moyenne | 1 h 30 – 2 h 30 | Faible à Modéré |
| `LocalAuthService` (hachage salé, session Keystore, révocation) | Élevée | 2 h – 3 h | Élevé (impacte `AuthSessionProvider` et RSI 2/3) |
| `LocalMediaService` + `B1` + `A2/A4/A5` locaux | Moyenne | 1 h 30 – 2 h 30 | Modéré |
| `SignalementsProvider` pagination locale + adaptation `B8` | Faible/Moyenne | 1 h – 1 h 30 | Modéré |
| Tests unitaires + build APK + recette téléphone vierge | Moyenne | 1 h 30 – 2 h | Critique si raccourci avant remise |

**Total réaliste :** ~7 h 30 à 11 h de travail soigné et testé (incluant la recette sur téléphone vierge).
