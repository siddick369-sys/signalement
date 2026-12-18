# 03 — CONFIGURATION DU MODE `SECURE_HTTPS`

**Usage prévu :** Mode par défaut sécurisé (chiffré TLS 1.2/1.3) pour démonstration sécurisée ou déploiement futur.

---

## 1. Démarrage du Backend Flask en HTTPS

```powershell
cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\backend_api
$env:APP_NETWORK_MODE = "secure_https"
python main_server.py
```

Comportement vérifié :
- `SSL_CERT_FILE` (`C:\Users\USER\.signalement_tls\server.pem`) et `SSL_KEY_FILE` (`C:\Users\USER\.signalement_tls\server.key`) sont chargés.
- Le certificat inclut les SAN `IP:192.168.1.235`, `IP:127.0.0.1`, `DNS:localhost`.
- Aucune clé privée n'est stockée dans le dépôt Git.

---

## 2. Compilation / Lancement Flutter en HTTPS strict

- **APK Android (flavor `secureHttps`) :**
  ```powershell
  cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\mobile_app_flutter
  flutter build apk --debug --flavor secureHttps --dart-define=APP_NETWORK_MODE=secure_https
  ```
- **Sécurité client (`SecureHttp`) :**
  - Charge uniquement le certificat public `assets/certs/local_ca.pem` dans un `SecurityContext(withTrustedRoots: true)`.
  - Rejette tout certificat non signé par la CA, expiré ou avec un SAN incorrect (`HandshakeException`).
  - Sur Android (`src/main/res/xml/network_security_config.xml`), `cleartextTrafficPermitted="false"` et `android:usesCleartextTraffic="false"` bloquent tout trafic HTTP en clair.
