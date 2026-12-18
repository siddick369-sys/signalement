# 05 — RÉSULTATS DES TESTS SUR APPAREIL ANDROID (REDMI 13C / ANDROID 15)

**Date :** 18 décembre 2026  
**Statut global appareil :** **NON EXÉCUTÉ (`NOT TESTED`)**

---

## 1. Vérification de la connexion appareil

- **`flutter devices`** :
  - `Windows (desktop)` — connecté
  - `Chrome (web)` — connecté
  - `Edge (web)` — connecté
  - **Aucun téléphone Android détecté en USB (`adb` absent du PATH et aucun appareil Android listé par `flutter devices`).**

---

## 2. Scénarios matériels non exécutés faute d'appareil connecté

### Test RSI 1 sur Redmi Android 15
- Installation du nouvel APK debug — `NOT TESTED`
- Vérification de la chaîne TLS avec `local_ca.pem` depuis Android 15 — `NOT TESTED`
- Connexion, consultation des signalements, upload multipart et logs backend HTTPS depuis le téléphone — `NOT TESTED`
- Rejet d'un certificat non reconnu sur appareil — `NOT TESTED`

### Test RSI 3 sur Redmi Android 15
- Connexion, fermeture complète de l'application (swipe/kill), relance et restauration automatique via `/auth/me` — `NOT TESTED`
- Déconnexion, relance et vérification de la suppression Keystore (`EncryptedSharedPreferences`) — `NOT TESTED`

---

## 3. Actions manuelles requises avant 12h00 pour certifier sur appareil

1. Rebrancher le Redmi 13C en USB avec le débogage USB activé.
2. Installer le nouvel APK `build\app\outputs\flutter-apk\app-debug.apk`.
3. Démarrer le backend HTTPS sur le PC (`python backend_api\main_server.py`) et vérifier que le pare-feu Windows autorise le port `5000` en TCP entrant.
4. Tester sur le téléphone : connexion -> fermeture complète de l'app -> réouverture (session toujours active) -> déconnexion -> réouverture (mode visiteur).
