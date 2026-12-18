# 🟦 Étape 3 — Edena : Validation Locale des Identifiants (Client Validator)

## 🎤 Exposé (50 secondes)
Mon rôle est la **validation locale côté client** avant toute émission sur le réseau.
Pourquoi valider localement ?
1. **Économie de bande passante** : inutile de contacter le serveur si les champs sont vides ou manifestement mal formés.
2. **Instantanéité du feedback** : l'utilisateur est averti en 0 ms si son mot de passe fait moins de 6 caractères ou si son identifiant est trop court (minimum 3 caractères alphanumériques).
3. **Protection contre les requêtes inutiles** : cela réduit la charge sur le microservice d'authentification.
Seules les requêtes validées avec succès sont transmises à Ayouba (Étape 4).

## 🖥️ Démo (50 secondes)
1. Tenter de soumettre le formulaire avec des champs vides : les erreurs locales s'affichent en rouge sans aucun appel réseau ✅
2. Taper un identifiant de 2 lettres et un mot de passe de 4 caractères : montrer le rejet local immédiat ✅
3. Saisir les bons formats (`demo` / `password123`) : validation réussie ✅
4. Cliquer sur « 3. Edena » dans le panneau démo pour tester l'API de validation syntaxique `/edena/validate` ✅

## 📌 Notions clés
- Validation préventive côté client (Client-side validation)
- Expressions régulières (Regex) et règles de longueur minimale
- Préservation des ressources serveur et amélioration de la réactivité UI
