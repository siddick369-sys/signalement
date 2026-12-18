# 07 — PROCÉDURE DE DÉMONSTRATION SUR REDMI 13C (`LOCAL_HTTP`)

**Prérequis :**
- PC et Redmi 13C sur le même réseau Wi-Fi (`192.168.1.235`).
- Pare-feu Windows autorisant TCP `5000` entrant.
- **Note :** Cette procédure n'a pas encore été exécutée sur le téléphone physique lors de cette session (`flutter devices` n'affichait aucun appareil Android en USB).

---

## Étapes de démonstration

1. **Démarrer Flask en HTTP local sur le PC :**
   ```powershell
   cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\backend_api
   $env:APP_NETWORK_MODE = "local_http"
   python main_server.py
   ```
   Vérifier dans la console : `APP_NETWORK_MODE : local_http` et `http://192.168.1.235:5000`.
2. **Installer l'APK `localHttp` sur le Redmi 13C :**
   `mobile_app_flutter\build\app\outputs\flutter-apk\app-localHttp-debug.apk`
   *(ou `flutter install --flavor localHttp --dart-define=APP_NETWORK_MODE=local_http` une fois le téléphone branché en USB).*
3. **Se connecter** avec `demo` / `password123` (ou un compte nouvellement inscrit).
4. **Créer un signalement** (type, titre, description, urgence A4, position GPS).
5. **Consulter les signalements** dans la liste (`B3`) et sur la carte (`B7`).
6. **Envoyer une photo** (`POST /api/upload` -> URL `http://192.168.1.235:5000/uploads/...` -> affichage `B6`).
7. **Fermer complètement l'application** (swipe depuis les applications récentes).
8. **Rouvrir l'application** : vérifier que la session est automatiquement restaurée via `GET /auth/me` (RSI 3).
9. **Se déconnecter** (bouton déconnexion / drawer).
10. **Fermer et rouvrir l'application** : vérifier le retour effectif en mode visiteur (jeton purgé d'Android Keystore).
