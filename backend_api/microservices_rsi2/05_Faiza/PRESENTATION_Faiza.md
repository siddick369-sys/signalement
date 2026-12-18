# 🟦 Étape 5 — Faiza : Microservice d'Émission du Jeton d'Accès (Token Issuer)

## 🎤 Exposé (50 secondes)
Mon rôle est **l'émission et la signature cryptographique du jeton d'accès** (Access Token) au standard **JWT (JSON Web Token)**.
Dès que les identifiants sont validés par Ayouba, mon microservice assemble le jeton composé de 3 parties délimitées par des points :
1. **Header** : indique le format (JWT) et l'algorithme de signature (`HS256` = HMAC-SHA256).
2. **Payload** : contient les claims utiles : `sub` (identifiant utilisateur), `username`, `iat` (date d'émission), `exp` (date d'expiration) et un identifiant unique de jeton `jti`.
3. **Signature** : calculée avec la clé secrète du serveur pour rendre le jeton infalsifiable.

## 🖥️ Démo (50 secondes)
1. Afficher la génération en direct d'un JWT sur le backend ✅
2. Montrer la décomposition des 3 blocs (Header en rouge, Payload en violet, Signature en bleu) ✅
3. Cliquer sur « 5. Faiza » dans le panneau démo pour appeler `/faiza/generate-token` et inspecter sa structure ✅
4. Démontrer que le payload est lisible côté client mais impossible à modifier sans invalider la signature ✅

## 📌 Notions clés
- Standard **RFC 7519 (JSON Web Token)**
- Algorithme **HMAC-SHA256** avec clé secrète
- Claims standards : `sub`, `iat`, `exp`, `jti`
