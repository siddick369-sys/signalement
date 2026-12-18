# 🟦 Étape 11 — Ita : Microservice de Déconnexion et Révocation (POST /auth/logout)

## 🎤 Exposé (50 secondes)
Mon rôle est la **procédure complète de déconnexion et d'invalidation du jeton**.
Dans les architectures basées sur des tokens sans état (stateless JWT), la déconnexion nécessite une double action :
1. **Côté mobile** : le bouton « Se déconnecter » déclenche la purge de la mémoire vive via `AuthSessionProvider` (le token devient `null` et l'interface repasse en mode visiteur).
2. **Côté serveur** : le mobile appelle `POST /auth/logout`. Mon microservice extrait l'identifiant unique du jeton (`jti`) et l'enregistre immédiatement dans la table `revoked_tokens` (liste noire).
Même si un tiers malveillant avait capturé le jeton avant la fin de son heure de validité, ce dernier est désormais **définitivement inutilisable**.

## 🖥️ Démo (50 secondes)
1. Cliquer sur l'icône de déconnexion dans la barre supérieure de l'application ✅
2. Constater le retour immédiat de l'UI en mode visiteur ✅
3. Cliquer sur « 11. Ita » dans le panneau démo pour déclencher `/ita/logout` puis `/ita/list-revoked` et montrer l'inscription en base du JTI révoqué ✅

## 📌 Notions clés
- Déconnexion synchrone : purge locale + révocation serveur
- Gestion d'une **liste noire (Blacklist / Revocation list)** via le claim `jti`
- Neutralisation immédiate du jeton avant l'échéance naturelle du TTL
