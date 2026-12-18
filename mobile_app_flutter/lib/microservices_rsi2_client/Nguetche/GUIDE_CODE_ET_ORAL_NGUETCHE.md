# Guide Code & Oral Complet — Nguetche (Étape 07 RSI 2 + RSI 3 Keystore + Cache SQLite B2)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 07) + RSI 3 (Persistance sécurisée du JWT) :** Réception du jeton côté client, sauvegarde chiffrée persistante via **`flutter_secure_storage` (Android Keystore / EncryptedSharedPreferences)** dans `SecureSessionStorage` + gestion réactive dans `AuthSessionProvider`, et restauration automatique au démarrage via `GET /auth/me`.
* **Module Socle Commun :** Base de données **SQLite mobile (B2)** (`B2SqliteDb`, schéma v2, index, cache hors-ligne des signalements serveur).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Nguetche**.  
> Je gère la **session utilisateur sécurisée et persistante (Étape 07 + RSI 3)** ainsi que le **stockage SQLite local (B2)** sur mobile.  
>  
> Côté session (`auth_session_provider.dart` et `secure_session_storage.dart`), dès que le backend valide le login ou l'inscription, `storeToken()` sauvegarde d'abord le JWT et ses métadonnées dans `FlutterSecureStorage` (adossé à Android Keystore avec `encryptedSharedPreferences: true`) **avant** d'activer l'état authentifié en mémoire et d'appeler `notifyListeners()`. Si on ferme complètement l'application et qu'on la relance, `restoreSession()` relit le JWT chiffré, appelle `GET /auth/me` (en HTTPS ou HTTP selon `APP_NETWORK_MODE`) : sur `200`, la session est restaurée ; sur `401/403`, le jeton est supprimé ; si le serveur est injoignable, le jeton est conservé sans être détruit. Lors du `logout()`, le jeton est révoqué côté serveur puis supprimé du stockage sécurisé même hors ligne.  
>  
> Côté base locale (`b2_sqlite_db.dart`), j'ai défini la table `signalements` (version 2 avec migration `onUpgrade`), deux index de performance (`idx_type` et `idx_synced`), et les opérations CRUD (`insert`, `cacheServerSignalements`, `getAll`, `getPendingSync`, `markSynced`, `delete`). En coupure réseau, `SignalementsProvider` relit ce cache local. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Stockage chiffré JWT (RSI 3) | `mobile_app_flutter/lib/services/secure_session_storage.dart` | `SecureSessionStorage`, `FlutterSecureKeyValueStore` (`AndroidOptions(encryptedSharedPreferences: true)`), `saveToken()`, `readSession()`, `deleteToken()` |
| Provider Session & Restauration | `mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart` | `AuthSessionProvider`, `storeToken()`, `restoreSession()` (`/auth/me`), `logout()`, `tokenPreview` (sans fuite JWT) |
| Initialisation sans course au démarrage | `mobile_app_flutter/lib/main.dart` | `MainScaffold.initState()` -> `await auth.restoreSession()` avant `B8OfflineQueue.startAutoSync()` |
| Base SQLite Mobile (B2) | `mobile_app_flutter/lib/core_20_sur_20/b2_sqlite_db.dart` | `B2SqliteDb`, `_initDb()` + `onUpgrade` v2, `idx_type` & `idx_synced`, `useMemoryFallback`, CRUD |
| Cache & lecture offline dans Liste | `mobile_app_flutter/lib/providers/signalements_provider.dart` | `B2SqliteDb.cacheServerSignalements()`, fallback `B2SqliteDb.getAll()` |
| Endpoint démo Python (RSI 2) | `backend_api/microservices_rsi2/07_Nguetche/token_session.py` | `_current_session`, `get_session()`, `store_token()` |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Où est stocké le JWT sur le téléphone et survit-il au redémarrage de l'application ? »**  
   *Réponse :* Montrer `secure_session_storage.dart` et `auth_session_provider.dart` : le JWT n'est plus uniquement en RAM ! Il est chiffré sur disque via `flutter_secure_storage` (Android Keystore / `EncryptedSharedPreferences`), jamais dans SQLite ni dans `SharedPreferences` en clair. Au redémarrage, `restoreSession()` le relit et le valide auprès du serveur via `GET /auth/me`.
2. **« Que se passe-t-il si le jeton sauvegardé est expiré ou révoqué, ou si le serveur est hors ligne au démarrage ? »**  
   *Réponse :* Montrer `_performRestore()` dans `auth_session_provider.dart` : si `/auth/me` répond `401` ou `403`, le JWT est supprimé (`deleteToken()`) et l'application repasse en mode visiteur. Si le serveur est injoignable (erreur réseau ou `5xx`), le JWT n'est **pas** supprimé (`serverUnreachable = true`).
3. **« Quels index avez-vous créés dans SQLite mobile et à quoi servent-ils ? »**  
   *Réponse :* Montrer `b2_sqlite_db.dart` : `idx_type` accélère les filtres par catégorie, et `idx_synced` accélère `getPendingSync()` (`WHERE is_synced = 0`) pour la file hors-ligne B8.
4. **« Comment gérez-vous la compatibilité entre Android (SQLite natif) et Flutter Web ? »**  
   *Réponse :* Montrer `b2_sqlite_db.dart` (`useMemoryFallback = kIsWeb`) : Android/iOS utilisent `sqflite` natif sur disque, tandis que Web et les tests VM utilisent `_webFallbackStore` pour éviter toute `MissingPluginException`.
5. **« Comment avez-vous ajouté `photos`, `user_id` et `last_error` sans perdre les données déjà enregistrées en v1 ? »**  
   *Réponse :* Montrer `onUpgrade` (`b2_sqlite_db.dart`) : migration non destructive par `ALTER TABLE` avec `try/catch`.
