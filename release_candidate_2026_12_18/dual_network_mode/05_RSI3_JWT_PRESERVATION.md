# 05 — PRÉSERVATION DE RSI 3 (PERSISTANCE SÉCURISÉE DU JWT)

**Statut :** Aucune régression — identique dans les deux modes (`local_http` et `secure_https`).

---

## 1. Garanties vérifiées

1. **Stockage Android Keystore :** `SecureSessionStorage` (`lib/services/secure_session_storage.dart`) utilise `FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true))`.
2. **Ordre de connexion :** `AuthSessionProvider.storeToken()` écrit dans `SecureSessionStorage` **avant** de passer `isAuthenticated` à `true` ; un échec de stockage bloque la connexion et affiche `storageError`.
3. **Restauration au démarrage :** `MainScaffold.initState()` appelle `await auth.restoreSession()` (via `GET ${ApiConfig.baseUrl}/auth/me`) **avant** `B8OfflineQueue.startAutoSync(...)`.
4. **Gestion des codes et erreurs :**
   - `200` : session restaurée.
   - `401` / `403` : suppression immédiate du JWT via `deleteToken()` et passage en mode visiteur.
   - Erreur réseau / `5xx` : le JWT reste protégé dans `SecureSessionStorage` (`serverUnreachable = true`).
5. **Déconnexion (`logout`) :** appelle `POST /auth/logout` si le serveur est joignable, puis exécute systématiquement `deleteToken()` et purge la RAM même hors ligne.
6. **Confidentialité :** aucune valeur de JWT n'est journalisée (`tokenPreview` retourne `'Session active (JWT chiffré — non affiché)'`).
