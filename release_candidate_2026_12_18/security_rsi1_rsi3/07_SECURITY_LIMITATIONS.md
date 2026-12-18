# 07 — LIMITATIONS DE SÉCURITÉ RESTANTES

**Date :** 18 décembre 2026

1. **Absence de validation sur appareil physique Android (Redmi 13C) pour cette version :** Le téléphone n'étant pas connecté en USB lors de l'exécution, l'APK recompilé avec `flutter_secure_storage` et `local_ca.pem` n'a pas encore été exécuté sur Android 15 réel.
2. **CA locale auto-hébergée (démonstration LAN) :** Le certificat serveur (`192.168.1.235`, `127.0.0.1`, `localhost`) est signé par une CA locale dédiée (`C:\Users\USER\.signalement_tls\local_ca.pem`) embarquée dans l'application plutôt que par une CA publique (Let's Encrypt) avec nom DNS. Si l'adresse IP Wi-Fi du PC change (`!= 192.168.1.235`), le certificat serveur devra être régénéré avec la nouvelle IP dans le SAN.
3. **Flask Werkzeug en développement :** Le serveur Flask utilise `ssl_context` Werkzeug pour la démonstration locale ; en production, un reverse proxy (Nginx + Gunicorn) reste recommandé.
4. **Flutter Web avec CA locale :** Sur navigateur Web (Chrome/Edge), `BrowserClient` s'appuie sur le magasin de certificats du système/navigateur (non testable via `SecurityContext` Dart) ; sur Windows/Chrome, il faut importer `local_ca.pem` dans les autorités racines de confiance si l'on teste en Web HTTPS.
5. **Mode hors ligne / serveur inaccessible au démarrage :** Si le serveur est injoignable lors de `restoreSession()`, le JWT est conservé en sécurité dans Android Keystore mais l'application ne débloque pas la session authentifiée tant que `/auth/me` n'a pas confirmé la validité du jeton (protection contre l'utilisation d'un jeton révoqué hors ligne).
