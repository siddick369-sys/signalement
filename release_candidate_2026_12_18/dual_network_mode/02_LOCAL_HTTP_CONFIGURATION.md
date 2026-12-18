# 02 — CONFIGURATION DU MODE `LOCAL_HTTP`

**Usage prévu :** Démonstration et développement sur réseau Wi-Fi local privé (PC + Redmi 13C) sans contrainte d'installation de certificat CA.

---

## 1. Démarrage du Backend Flask en HTTP local

```powershell
cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\backend_api
$env:APP_NETWORK_MODE = "local_http"
python main_server.py
```

Comportement vérifié dans `backend_api/config.py` et `main_server.py` :
- `APP_NETWORK_MODE = "local_http"` force `DISABLE_TLS = True`.
- Flask démarre sans `ssl_context` sur `http://0.0.0.0:5000` (joignable via `http://192.168.1.235:5000` depuis le Redmi 13C et `http://localhost:5000` en local).
- `POST /api/upload` retourne des URLs `http://192.168.1.235:5000/uploads/<fichier>`.

---

## 2. Compilation / Lancement Flutter en HTTP local

- **APK Android (flavor `localHttp`) :**
  ```powershell
  cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\mobile_app_flutter
  flutter build apk --debug --flavor localHttp --dart-define=APP_NETWORK_MODE=local_http
  ```
- **Tests Flutter en mode HTTP local :**
  ```powershell
  flutter test --dart-define=APP_NETWORK_MODE=local_http
  ```

---

## 3. Ce qui ne change pas en mode `LOCAL_HTTP`

- Aucun `badCertificateCallback` ni `HttpOverrides.global` n'est ajouté.
- Les certificats TLS de `C:\Users\USER\.signalement_tls\` restent intacts hors dépôt.
- La persistance JWT RSI 3 (`flutter_secure_storage`) reste 100 % active.
- B1–B8, A2/A4/A5 et les 12 microservices RSI 2 fonctionnent identiquement via `ApiConfig.baseUrl`.
