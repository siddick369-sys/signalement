# P7_3_FCM — Finalisation FCM HTTP v1 OAuth2 (LOT D)

**Statut :** **`VALIDATED WITH LIMITATIONS`**

## 1. Backend Flask (`backend_api/p7_features.py`, `requirements.txt`)
- **`google-auth==2.47.0`** ajouté à `requirements.txt` (remplace l'ancien jeton statique d'1 h).
- `_get_fcm_oauth_credentials()` charge `FCM_SERVICE_ACCOUNT_JSON` (scope `https://www.googleapis.com/auth/firebase.messaging`) et renouvelle automatiquement le jeton OAuth2.
- `send_fcm_push_if_configured()` gère :
  - `401` : rafraîchissement OAuth2 automatique + 1 nouvelle tentative.
  - `400` / `404` : suppression automatique du token FCM obsolète dans `push_tokens`.
  - `403` / `429` : journalisation sécurisée sans fuite de secret.
- **Test unitaire exécuté (`test_11_fcm_oauth2_refresh_and_stale_token_cleanup` — PASS)** : vérifie le refresh OAuth2 sur `401` puis la suppression du token obsolète sur `404`.

## 2. Configuration Android & éléments externes manquants
- **Package ID Android vérifié (`android/app/build.gradle.kts`) :**
  - `secureHttps` : `com.example.signalement_urbain`
  - `localHttp` : `com.example.signalement_urbain.localhttp`
- **Éléments externes manquants :**
  1. `google-services.json` (non fourni, à placer dans `mobile_app_flutter/android/app/` pour le package `com.example.signalement_urbain`).
  2. Dépendances Flutter `firebase_core` + `firebase_messaging` + gestionnaire background (`@pragma('vm:entry-point')`) à ajouter une fois `google-services.json` disponible.
  3. Variable Render `FCM_SERVICE_ACCOUNT_JSON` (contenu JSON du compte de service Firebase, jamais commité dans Git).
- **Conclusion honnête :** les notifications système lorsque l'application est fermée ne sont **pas encore actives** sans ces éléments Firebase externes.
