# 🟦 Étape 12 — Tres_Simple : Blocage Post-Déconnexion, Schéma & Fiche Livrable

## 🎤 Exposé (50 secondes)
Mon rôle est **la clôture de la démonstration, la preuve du blocage post-déconnexion et la présentation des livrables**.
Pour prouver formellement au jury que la sécurité est sans faille :
1. Nous réémettons la requête protégée précédente en utilisant l'ancien jeton qui vient d'être révoqué par Ita.
2. Le serveur rejette catégoriquement avec un **401 Unauthorized** car le JTI est présent dans la table `revoked_tokens`.
3. Nous présentons le **schéma récapitulatif complet du parcours** reliant nos 12 dossiers séquentiels ainsi que la **fiche livrable d'une page (FICHE_RSI2.md)** répondant scrupuleusement aux critères du document académique.

## 🖥️ Démo (50 secondes)
1. Lancer le bouton de test post-déconnexion dans Flutter : constater le retour rouge 401 Unauthorized immédiat ✅
2. Cliquer sur « 12. Tres_Simple » dans le panneau démo pour appeler `/tres-simple/test-post-logout-access` ✅
3. Présenter à l'écran le schéma Mermaid du flux et la fiche de synthèse des 12 membres ✅

## 📌 Notions clés
- Preuve par test d'intrusion négatif (Negative Testing)
- Vérification de l'étanchéité post-déconnexion
- Schéma architectural global et fiche de synthèse d'une page
