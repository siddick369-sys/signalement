# Guide Code & Oral Complet — Faiza (Étape 05 RSI 2 + JWT & Statut B5 HTTPS)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 05) :** Émission, signature cryptographique **JWT HS256** et inspecteur visuel (`TokenInspector`).
* **Module Socle Commun :** Standard **JSON B5**, configuration **HTTPS / TLS optionnelle** dans `main_server.py`, et gestion de la clé secrète JWT (`config.py`).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Faiza**.  
> Mon module gère la création cryptographique du jeton d'accès et la conformité de nos échanges serveur **B5**.  
>  
> Dans `main_server.py` (`generate_token`) et `05_Faiza/token_issuer.py`, j'utilise **PyJWT** avec l'algorithme **HS256** (HMAC-SHA256). Le jeton contient 3 parties séparées par des points : le Header, le Payload (`sub`, `username`, `jti` UUID pour la révocation, `iat`, `exp` à `+3600s`), et la Signature. Côté Flutter, `TokenInspector` (`token_inspector.dart`) décode le Header et le Payload en Base64URL pour l'inspection.  
>  
> Pour l'exigence **B5 (JSON et HTTPS)** : toutes nos communications sont au format JSON ; côté serveur, j'ai ajouté le support `SSL_CERT_FILE` / `SSL_KEY_FILE` dans `main_server.py`, mais par honnêteté technique, en démonstration Wi-Fi locale sans certificat CA installé sur le téléphone, l'application communique en HTTP. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Émission du JWT principal | `backend_api/main_server.py` | `generate_token()` (L.182-190), `expires_in: JWT_TTL_SECONDS` (L.270 & 315) |
| Clé secrète & TTL centralisés | `backend_api/config.py` | `SECRET_KEY` (L.12-15), `JWT_TTL_SECONDS = 3600` (L.16) |
| Microservice émetteur & parseur | `backend_api/microservices_rsi2/05_Faiza/token_issuer.py` | `parse_jwt_unverified()` (L.12-27), `generate()` (L.29-70) |
| Inspecteur JWT Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Faiza/token_inspector.dart` | `decodeJwt()` (L.13-35), `TokenInspector.build()` (L.38-71) |
| Support TLS optionnel Backend | `backend_api/main_server.py` | `if __name__ == "__main__":` (`ssl_context=ssl_ctx`, L.702-716) |
| Config transport Android | `mobile_app_flutter/android/app/src/main/AndroidManifest.xml` | `android:usesCleartextTraffic="true"` (L.17) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Le payload d'un JWT est-il chiffré ? Peut-on y mettre le mot de passe ? »**  
   *Réponse :* **Non !** Montrer `token_inspector.dart` L.24-25 : un simple `base64Decode` lit le payload sans clé. Il est uniquement **signé** pour garantir l'intégrité (non-modification), jamais chiffré. Aucun mot de passe n'y figure.
2. **« Que se passe-t-il si quelqu'un modifie `username` dans le payload ? »**  
   *Réponse :* La signature HMAC-SHA256 calculée avec `SECRET_KEY` ne correspondra plus, et `jwt.decode()` côté serveur (`main_server.py` L.210) lèvera `InvalidTokenError` $\rightarrow$ `401 Unauthorized`.
3. **« Pourquoi HTTP au lieu de HTTPS sur le téléphone aujourd'hui ? »**  
   *Réponse :* Un certificat auto-signé sur une IP Wi-Fi privée (`192.168.1.235`) est rejeté par Android sauf à contourner la vérification TLS (ce qui est une mauvaise pratique sécurité) ou à installer une autorité de certification sur le téléphone. Nous avons gardé le serveur fonctionnel en HTTP local tout en préparant `ssl_context` dans `main_server.py` pour la production.
4. **« À quoi sert `JWT_SECRET_KEY` dans `config.py` ? »**  
   *Réponse :* Permet de surcharger la clé par variable d'environnement en production sans la modifier dans le code source.
