# 🟦 Étape 4 — Ayouba : Microservice Backend de Vérification (POST /auth/verify)

## 🎤 Exposé (50 secondes)
Mon rôle est la **vérification sécurisée des identifiants côté serveur**.
Une fois validés par Edena, les identifiants arrivent sur le backend.
Mon microservice applique la règle fondamentale de sécurité : **ne jamais stocker ni comparer de mot de passe en clair**.
J'applique une fonction de hachage cryptographique **SHA-256** au mot de passe reçu, puis j'interroge la table `users`.
Si la correspondance échoue → je réponds avec un code strict **401 Unauthorized** pour bloquer l'accès.
Si la correspondance est exacte → j'extrais l'identifiant unique de l'utilisateur (`user_id`) et je passe la main à Faiza (Étape 5).

## 🖥️ Démo (50 secondes)
1. Simuler une tentative avec un mauvais mot de passe : le serveur retourne immédiatement un code 401 Unauthorized avec message d'erreur ✅
2. Soumettre les identifiants valides (`demo` / `password123`) : le serveur retourne un code 200 OK avec le `user_id` ✅
3. Cliquer sur « 4. Ayouba » dans l'onglet démo pour tester l'endpoint `/ayouba/verify-credentials` en direct ✅

## 📌 Notions clés
- Sécurité cryptographique : hachage **SHA-256** irréversible
- Code HTTP **401 Unauthorized** pour l'authentification échouée
- Requête paramétrée SQLite pour se prémunir des injections SQL
