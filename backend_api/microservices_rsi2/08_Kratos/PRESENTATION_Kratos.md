# 🟦 Étape 8 — Kratos : Injection de l'En-tête HTTP Authorization

## 🎤 Exposé (50 secondes)
Mon rôle est la **construction et l'injection de l'en-tête HTTP `Authorization`**.
Pour qu'une requête cliente accède à une ressource protégée, elle doit prouver son identité selon le schéma standardisé **Bearer Token (RFC 6750)**.
Mon module client agit comme un **intercepteur HTTP** :
Dès qu'une requête sortante vise une route protégée (comme l'envoi de signalement B1), l'intercepteur lit le jeton en mémoire vive (fourni par Nguetche) et injecte la ligne d'en-tête :
`Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`
Le développeur de l'UI n'a plus à injecter manuellement le jeton à chaque requête, tout est automatisé et centralisé.

## 🖥️ Démo (50 secondes)
1. Inspecter les headers réseau d'une requête avant son départ ✅
2. Montrer la ligne `Authorization: Bearer <token>` générée automatiquement ✅
3. Cliquer sur « 8. Kratos » dans le panneau démo pour appeler `/kratos/build-header` et observer la structure exacte de l'en-tête ✅

## 📌 Notions clés
- Schéma standard **Bearer Token** dans l'en-tête HTTP
- Concept d'intercepteur réseau (`HttpClientInterceptor` / wrapper)
- Découplage de la logique métier et de la logique de transport d'authentification
