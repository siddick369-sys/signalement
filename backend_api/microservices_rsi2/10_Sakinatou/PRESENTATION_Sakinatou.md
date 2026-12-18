# 🟦 Étape 10 — Sakinatou : Gardien Backend des Requêtes Protégées (Auth Middleware)

## 🎤 Exposé (50 secondes)
Mon rôle est le **contrôle de sécurité côté serveur sur chaque route protégée**.
Mon middleware d'authentification intercepte la requête avant même qu'elle n'atteigne le contrôleur d'enregistrement en base.
J'effectue **4 contrôles consécutifs stricts** :
1. Présence de l'en-tête `Authorization` sous le format `Bearer <token>`.
2. Vérification cryptographique de la signature avec notre clé secrète.
3. Vérification de la non-expiration du timestamp `exp`.
4. Consultation de la table des jetons révoqués (`revoked_tokens`) pour s'assurer qu'aucune déconnexion n'a eu lieu.
Si tous les voyants sont au vert, je transmets au contrôleur qui répond **201 Created**.
Sinon, la requête est refoulée immédiatement avec un code **401 Unauthorized**.

## 🖥️ Démo (50 secondes)
1. Envoyer une création de signalement avec jeton valide : montrer la réponse serveur **201 Created** et le signalement inséré en base ✅
2. Tenter la même requête sans jeton ou avec un jeton falsifié : montrer le blocage immédiat avec le code **401 Unauthorized** ✅
3. Cliquer sur « 10. Sakinatou » dans le panneau démo pour tester l'endpoint `/sakinatou/verify-header-token` ✅

## 📌 Notions clés
- Patron de conception **Middleware / Guard**
- Codes de statut HTTP : **201 Created** (succès) vs **401 Unauthorized** (échec)
- Atomicité du contrôle de sécurité avant toute altération de la base de données
