# 🟦 Étape 9 — Moubeke : Envoi de la Requête Protégée Côté Client (Création B1)

## 🎤 Exposé (50 secondes)
Mon rôle est **l'envoi effectif de la requête protégée de création de signalement (B1)**.
Après l'injection transparente de l'en-tête par Kratos, mon module Flutter envoie les données complètes saisies par l'utilisateur :
- Type de signalement (voirie, déchets, éclairage...)
- Titre et description détaillée
- Coordonnées GPS (latitude / longitude)
- Photo et niveau d'urgence (A4)
Cette requête POST HTTP(S) voyage avec le jeton Bearer dans les headers.
C'est le moment crucial où l'application démontre que la fonctionnalité reine du projet (B1) est conditionnée par l'authentification préalable (B4).

## 🖥️ Démo (50 secondes)
1. Remplir le formulaire de création B1 avec un compte connecté ✅
2. Lancer l'envoi vers `/api/signalements` ✅
3. Cliquer sur « 9. Moubeke » dans le panneau démo pour appeler `/moubeke/prepare-payload` et visualiser la charge utile prête à partir ✅
4. Constater que la requête part bien avec le token Bearer actif ✅

## 📌 Notions clés
- Méthode HTTP **POST** avec payload JSON structuré
- Passage d'une fonctionnalité libre à une fonctionnalité protégée
- Intégration de B1 (Création signalement) avec B4 (Authentification)
