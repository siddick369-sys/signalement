# P7_3_REDMI13C_TEST_PLAN — Protocole de tests réels sur Xiaomi Redmi 13C (LOT G)

**Appareil cible :** Xiaomi Redmi 13C (`23106RN0DA`, Android 15)  
**APK :** `mobile_app_flutter/build/app/outputs/flutter-apk/app-secureHttps-release.apk` (`API_BASE_URL=https://signalement-urbain-api.onrender.com`)  
**Prérequis avant exécution :** `GET https://signalement-urbain-api.onrender.com/ready` à `200` + migration `006_p7_features.sql` appliquée en Production + redéploiement Render du code P7.

| # | Test | Étapes | Résultat attendu | Observé | Statut |
|---|---|---|---|---|---|
| 1 | Inscription | Ouvrir Connexion → S'inscrire → créer un compte | Compte créé, session active | À remplir | NOT TESTED |
| 2 | Connexion | Se connecter avec identifiant/mot de passe | Accès authentifié, JWT sauvegardé | À remplir | NOT TESTED |
| 3 | Déconnexion | Mon compte → Se déconnecter | Retour visiteur, cache vidé | À remplir | NOT TESTED |
| 4 | Création signalement | Bouton `+` → remplir champs → Envoyer | HTTP 201, visible liste & carte | À remplir | NOT TESTED |
| 5 | Capture photo | Dans création → Caméra → prendre photo | Prévisualisation + upload réussi | À remplir | NOT TESTED |
| 6 | Sélection galerie | Dans création → Galerie → choisir photo | Prévisualisation + upload réussi | À remplir | NOT TESTED |
| 7 | Upload photo Supabase | Publier un signalement avec photo | URL `/api/media/...` stockée en privé | À remplir | NOT TESTED |
| 8 | Affichage photo | Ouvrir le détail du signalement créé | Image affichée sans erreur | À remplir | NOT TESTED |
| 9 | GPS | Autoriser GPS dans création ou carte | Coordonnées réelles acquises | À remplir | NOT TESTED |
| 10 | Carte interactive | Onglet Carte → zoom/déplacement → clic marqueur | Marqueurs affichés, fiche ouverte | À remplir | NOT TESTED |
| 11 | Filtrage & pagination | Filtrer par type/statut/urgence + Charger plus | Liste filtrée sans doublons | À remplir | NOT TESTED |
| 12 | Mode clair | Mon compte → Thème Clair → redémarrer app | Thème clair conservé | À remplir | NOT TESTED |
| 13 | Mode sombre | Mon compte → Thème Sombre → redémarrer app | Thème sombre conservé | À remplir | NOT TESTED |
| 14 | Mode automatique | Mon compte → Thème Auto | Suit le thème Android 15 | À remplir | NOT TESTED |
| 15 | Cache local | Ouvrir Mon compte / liste deux fois | Compteur cache incrémenté, affichage fluide | À remplir | NOT TESTED |
| 16 | Fonctionnement hors ligne | Couper Wi-Fi/4G → créer un signalement | Sauvegardé en file SQLite B8 | À remplir | NOT TESTED |
| 17 | Synchronisation réseau | Rétablir Internet → ouvrir file B8 / attendre sync | Signalement synchronisé vers serveur | À remplir | NOT TESTED |
| 18 | Notifications in-app | Cloche de notifications → consulter | Historique affiché, lu/non lu | À remplir | NOT TESTED |
| 19 | Push app ouverte | Envoyer message/statut (si FCM configuré) | Notification reçue | À remplir | BLOCKED (FCM externe requis) |
| 20 | Push arrière-plan | App en arrière-plan (si FCM configuré) | Notification système | À remplir | BLOCKED (FCM externe requis) |
| 21 | Push app fermée | App tuée (si FCM configuré) | Notification système + clic ouvre écran | À remplir | BLOCKED (FCM externe requis) |
| 22 | Avatar | Mon compte → Galerie/Caméra → Retirer | Avatar uploadé, affiché puis supprimé | À remplir | NOT TESTED |
| 23 | Chat & consentement | Détail signalement tiers → Contacter → Accepter | Envoi bloqué avant acceptation, actif après | À remplir | NOT TESTED |
| 24 | Blocage utilisateur | Chat → Menu → Bloquer | Conversation fermée, envoi refusé | À remplir | NOT TESTED |
| 25 | Signalement utilisateur | Détail ou Chat → Signaler cet utilisateur | Signalement transmis (HTTP 201) | À remplir | NOT TESTED |
| 26 | Modération admin | Compte admin → Signalements utilisateurs → Décider | Sanction appliquée + audit log | À remplir | NOT TESTED |
| 27 | Préférences notifications | Mon compte → Switch Notifications push | Préférence persistée en base | À remplir | NOT TESTED |
| 28 | Anti-bot Turnstile | Inscription/Connexion (si Turnstile activé) | Jeton requis et vérifié | À remplir | BLOCKED (Turnstile non configuré) |
