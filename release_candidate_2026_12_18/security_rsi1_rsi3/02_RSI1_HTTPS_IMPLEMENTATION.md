# 02 — IMPLÉMENTATION RSI 1 : HTTPS / TLS

**Date :** 18 décembre 2026  
**Périmètre :** Backend Flask + Client Flutter + Configuration Android

---

## 1. Architecture choisie

Pour une démonstration sur réseau Wi-Fi local (téléphone Android physique connecté au PC Flask sur `192.168.1.235:5000`), la solution retenue est une **Autorité de Certification (CA) locale dédiée** générée hors dépôt (`C:\Users\USER\.signalement_tls\`) avec un certificat serveur signé incluant les **Subject Alternative Names (SAN)** exacts :
- `IP:192.168.1.235` (IP Wi-Fi du serveur)
- `IP:127.0.0.1` (boucle locale)
- `DNS:localhost` (Web / développement local)

**Séparation publique / privée :**
- Les clés privées (`local_ca.key`, `server.key`) et le certificat serveur (`server.pem`) restent **strictement hors du dépôt** dans `C:\Users\USER\.signalement_tls\`.
- Seul le certificat public de la CA (`local_ca.pem`) est embarqué dans `mobile_app_flutter/assets/certs/local_ca.pem` et `mobile_app_flutter/android/app/src/main/res/raw/local_ca.pem`.

---

## 2. Modifications Backend

- `backend_api/config.py` :
  - Ajout de `DEFAULT_TLS_DIR = os.path.join(os.path.expanduser("~"), ".signalement_tls")`.
  - Ajout de `SSL_CERT_FILE`, `SSL_KEY_FILE`, et `DISABLE_TLS`.
- `backend_api/main_server.py` :
  - Import de `SSL_CERT_FILE`, `SSL_KEY_FILE`, `DISABLE_TLS`.
  - Activation automatique de `ssl_context=(SSL_CERT_FILE, SSL_KEY_FILE)` au démarrage si les fichiers existent et `DISABLE_TLS` est faux.
  - Les URLs générées par `build_upload_url` reflètent automatiquement le schéma `https://` de la requête.

---

## 3. Modifications Android & Flutter

- `mobile_app_flutter/android/app/src/main/res/xml/network_security_config.xml` :
  - `cleartextTrafficPermitted="false"` (refus du trafic HTTP en clair).
  - `<trust-anchors>` incluant `system` et `@raw/local_ca`.
- `mobile_app_flutter/android/app/src/main/AndroidManifest.xml` :
  - `android:networkSecurityConfig="@xml/network_security_config"`
  - `android:usesCleartextTraffic="false"`
- `mobile_app_flutter/lib/services/secure_http/` (`secure_http.dart`, `secure_http_io.dart`, `secure_http_web.dart`) :
  - Client TLS strict utilisant `SecurityContext(withTrustedRoots: true)..setTrustedCertificatesBytes(caPemBytes)` et `IOClient(HttpClient(context: ctx))`.
  - **Aucun** `badCertificateCallback` ni `HttpOverrides.global` permissif.
- `mobile_app_flutter/lib/main.dart` :
  - `main()` rendu `async`, appelant `WidgetsFlutterBinding.ensureInitialized()` et `await SecureHttp.init()` avant `runApp(...)`.
- Remplacement de tous les appels réseau HTTP par `https://` et `SecureHttp.client` / `SecureHttp.sendMultipart` dans :
  - `lib/config/api_config.dart` (`https://localhost:5000`, `https://$serverIp:5000`)
  - `lib/core_20_sur_20/b5_https_client.dart`
  - `lib/microservices_rsi2_client/Ayouba/auth_http_client.dart` (suppression également du fallback simulé offline sur `login()`)
  - `lib/microservices_rsi2_client/Kratos/auth_interceptor.dart`
  - `lib/providers/signalements_provider.dart`
  - `lib/core_20_sur_20/b8_offline_queue.dart`
  - `lib/microservices_rsi2_client/Tres_Simple/post_logout_test.dart`
  - `lib/widgets/app_photo_gallery.dart` (chargement HTTPS authentifié/vérifié des images `/uploads/`)
