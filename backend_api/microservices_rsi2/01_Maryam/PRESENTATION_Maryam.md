# 🟦 Étape 1 — Maryam : Contrôle d'accès Mode Visiteur

## 🎤 Exposé (50 secondes)
Mon rôle est le **gardien d'accès** de l'application de signalement urbain.
Je distingue deux modes d'utilisation : le **mode visiteur** (sans compte) et le **mode connecté**.
Un visiteur a le droit de **consulter librement la liste paginée et la carte** sans aucune authentification.
Cependant, dès qu'il clique sur l'action **« Créer un signalement »**, mon module intercepte la requête.
Comme aucun jeton d'authentification valide n'est présent dans la session, l'action est **immédiatement bloquée** et l'utilisateur est redirigé vers l'écran de connexion de Siddick.
Côté backend, la route `/maryam/check-access` valide ce comportement avec un statut 403 Forbidden.

## 🖥️ Démo (50 secondes)
1. Dans l'application, montrer qu'on parcourt les signalements sans être connecté (mode invité) ✅
2. Cliquer sur le bouton flottant « Créer un signalement » : l'accès est bloqué et l'écran de connexion s'affiche ✅
3. Cliquer sur le bouton « 1. Maryam » dans l'onglet démo pour tester l'API `/maryam/check-access` ✅
4. Constater que la consultation est autorisée mais que la création requiert une session ✅

## 📌 Notions clés
- Séparation des droits : consultation publique vs création authentifiée
- Code HTTP **403 Forbidden** en cas de tentative non autorisée
- Redirection automatique vers le formulaire d'authentification
