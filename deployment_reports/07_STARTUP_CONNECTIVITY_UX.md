# 07 — FENÊTRE D'INFORMATION INTERNET AU LANCEMENT (PHASE 7)

---

## 1. Architecture & Distinction des états (`lib/services/connectivity_service.dart`)

Au démarrage de l'application (`MainScaffold.initState()`), `ConnectivityService.checkBackendHealth()` sonde `GET ${ApiConfig.baseUrl}/health` et distingue quatre états réels :

1. **`connected`** (`/health` -> `200`) : accès en ligne normal, restauration JWT `/auth/me` et chargement `SignalementsProvider`.
2. **`noInternet`** (`SocketException` + échec sonde Internet) : aucune connexion Wi-Fi/données mobiles active.
3. **`serverWakingUp`** (`TimeoutException` ou HTTP `502`/`503`/`504` avec Internet actif) : instance gratuite Render en cours de sortie de veille (*cold start*).
4. **`serverUnavailable`** (Internet actif, serveur refusant la connexion ou autre erreur HTTP).

---

## 2. Fenêtre d'information UX (`lib/widgets/connectivity_info_dialog.dart`)

- **Titre exact :** `Connexion Internet requise`
- **Message explicatif :** informatif, sans jargon technique, avec encadré sur la conservation hors ligne `B8`.
- **Bouton principal — `Réessayer` :** lance une vérification unique avec timeout allongé (`20 s` pour laisser le conteneur Render démarrer) ; en cas de succès, ferme automatiquement la fenêtre, affiche une confirmation verte et relance `restoreSession()`, `fetchSignalements()` et `B8OfflineQueue.syncPending()`.
- **Bouton secondaire — `Continuer en mode hors ligne` :** ferme la fenêtre sans boucler, conserve un indicateur discret dans la barre d'action permettant de retester plus tard, et laisse accéder aux données SQLite locales (`B2`) et à la file `B8`.
