# 🟦 Étape 2 — Siddick : Interface de l'Écran de Connexion (UI Login)

## 🎤 Exposé (50 secondes)
Mon rôle est la **conception et l'ergonomie de l'écran de connexion**.
Pour offrir une expérience fluide et sécurisée :
1. Deux champs de saisie structurés : **Identifiant** (texte) et **Mot de passe** (masqué par défaut).
2. Un bouton interactif avec icône d'œil permettant d'afficher ou masquer les caractères du mot de passe.
3. Un bouton de soumission « Se connecter » qui se transforme dynamiquement en **indicateur de chargement** (spinner) pour éviter les doubles clics accidentels pendant l'attente du réseau.
4. Des zones de notification d'erreur stylisées intégrées directement sous les champs.

## 🖥️ Démo (50 secondes)
1. Présenter l'écran de connexion sur Flutter ✅
2. Taper un mot de passe et utiliser l'icône œil pour vérifier le basculement visuel (obscureText) ✅
3. Cliquer sur le bouton « 2. Siddick » dans le panneau démo pour inspecter les métadonnées de l'interface (`/siddick/preview-login`) ✅
4. Montrer le spinner d'attente pendant la soumission du formulaire ✅

## 📌 Notions clés
- `TextField` Flutter avec `obscureText: bool`
- Feedback visuel utilisateur : bouton désactivé et `CircularProgressIndicator`
- Ergonomie et sécurité visuelle lors de la saisie d'identifiants
