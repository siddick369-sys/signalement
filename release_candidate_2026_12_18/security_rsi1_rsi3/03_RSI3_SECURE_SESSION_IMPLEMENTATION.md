# 03 — IMPLÉMENTATION RSI 3 : PERSISTANCE SÉCURISÉE DU JWT

**Date :** 18 décembre 2026  
**Dépendance :** `flutter_secure_storage: ^9.2.2` (résolue en `9.2.4` dans `pubspec.yaml`)

---

## 1. Stockage sécurisé dédié

- Fichier : `mobile_app_flutter/lib/services/secure_session_storage.dart`
- Utilise `FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true))` adossé à Android Keystore.
- Interface `SecureKeyValueStore` injectable pour tests unitaires sans contournement de sécurité.
- Méthodes exposées : `saveToken(...)`, `readToken()`, `readSession()`, `deleteToken()`.
- **Aucune** journalisation du JWT brut ni stockage dans `SharedPreferences` ou SQLite en clair.

---

## 2. Cycle de vie dans `AuthSessionProvider`

Fichier : `mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart`

- **Connexion / Inscription (`storeToken`) :**
  - Sauvegarde le JWT et ses métadonnées dans `SecureSessionStorage` **avant** d'activer l'état authentifié en mémoire.
  - En cas d'échec de sauvegarde, retourne `false`, renseigne `storageError` et n'active pas la session.
  - Mis à jour dans `login_screen.dart` et `register_screen.dart` (attente `await auth.storeToken(...)` et affichage d'erreur si `false`).
- **Restauration au démarrage (`restoreSession`) :**
  - Appelée dans `MainScaffold.initState()` (`main.dart`) **avant** `B8OfflineQueue.startAutoSync(...)` afin d'éviter toute condition de course.
  - Si aucun JWT n'est stocké : mode visiteur immédiat sans appel réseau.
  - Si un JWT existe : appel `GET ${ApiConfig.baseUrl}/auth/me` via `SecureHttp.client`.
    - `200` : restaure la session authentifiée.
    - `401` / `403` : supprime le JWT du stockage sécurisé et repasse en mode visiteur.
    - Erreur réseau / `5xx` : conserve le JWT dans le stockage sécurisé et marque `serverUnreachable = true` (pas de suppression abusive hors ligne).
- **Déconnexion (`logout`) :**
  - Tente `POST /auth/logout` côté serveur lorsque le réseau est disponible.
  - Supprime systématiquement le JWT du `SecureSessionStorage` et purge la RAM, même si le serveur est hors ligne.
  - `tokenPreview` n'expose aucun caractère du JWT (`Session active (JWT chiffré — non affiché)`).
