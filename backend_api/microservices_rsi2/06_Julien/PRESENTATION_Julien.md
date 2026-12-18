# 🟦 Étape 6 — Julien : Gestion de la Durée de Validité du Jeton (Token TTL / Expiration)

## 🎤 Exposé (50 secondes)
Mon rôle est la **gestion du cycle de vie temporel du jeton (TTL - Time-To-Live)**.
Un jeton d'authentification ne doit jamais être permanent afin de limiter les risques en cas de vol ou d'interception.
À sa création par Faiza, le jeton reçoit un claim `exp` fixé ici à **3600 secondes (1 heure)**.
Mon module calcule en temps réel :
1. Le **temps restant** avant expiration : `exp - now`.
2. Le pourcentage d'autonomie restant pour alimenter une jauge visuelle sur le mobile.
3. Dès que le temps restant atteint 0, toute requête utilisant ce jeton est rejetée par le serveur avec un statut **401 Token Expiré**, imposant une nouvelle authentification.

## 🖥️ Démo (50 secondes)
1. Présenter la jauge de validité et le compte à rebours dynamique dans Flutter ✅
2. Cliquer sur « 6. Julien » dans le panneau démo pour inspecter le TTL via `/julien/calculate-ttl` ✅
3. Simuler le cas où le jeton a dépassé sa date : montrer l'erreur `ExpiredSignatureError` et le retour 401 ✅

## 📌 Notions clés
- Claim standard `exp` (timestamp Unix d'expiration)
- Compromis sécurité/ergonomie du TTL (durée courte vs renouvellement)
- Invalidation automatique sans accès base dès que `now > exp`
