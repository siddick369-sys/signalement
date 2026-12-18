# 05 — GUIDE DE TEST POUR LE PROFESSEUR

## 1. Identité de l'APK remis
- **Fichier :** `Signalement_Urbain_Final.apk`
- **Nom affiché :** `Signalement Urbain` | **Application ID :** `com.example.signalement_urbain.localhttp`
- **Compatibilité :** Android 7.0+ (`minSdk 24`, `targetSdk 36`)
- **Mode réseau :** `local_http` (conçu pour fonctionner sur réseau Wi-Fi ou Point d'accès mobile avec le PC serveur).

---

## 2. Comment tester notre application en moins de 5 minutes

### Prérequis (1 minute)
1. **Installer l'application :** transférer `Signalement_Urbain_Final.apk` sur votre téléphone Android, l'ouvrir et autoriser l'installation depuis cette source.
2. **Connecter au serveur du groupe :** connecter votre téléphone au **même Wi-Fi ou Point d'accès mobile** que l'ordinateur hébergeant le backend Flask (démarré en `local_http`).

### Parcours de test pas à pas (4 minutes)
1. **Configurer l'adresse du serveur (30 s) :**
   Ouvrir l'application -> ouvrir le menu en haut à gauche (**☰**) -> toucher **« IP du serveur (Hotspot) »** -> saisir l'adresse IPv4 communiquée par le groupe (ex. `192.168.43.xxx`) -> **Enregistrer**.
2. **Tester le mode visiteur et la carte (45 s) :**
   Parcourir la **Liste** des signalements, basculer sur l'onglet **Carte**, appuyer sur **Ma position** (accepter la permission GPS), puis appuyer sur le bouton **Créer** pour vérifier le blocage visiteur.
3. **Se connecter (30 s) :**
   Utiliser le compte de démonstration documenté (`demo` / `password123`) ou créer un nouveau compte via **« S'inscrire »**.
4. **Créer un signalement complet avec photo et GPS (1 min) :**
   Appuyer sur **Créer un signalement** -> choisir une catégorie -> saisir titre, description et niveau d'urgence -> ajouter une photo (caméra ou galerie, accepter la permission) -> valider la position GPS -> **Envoyer**. Vérifier son apparition immédiate dans la **Liste**, sur la **Carte**, et avec son **Service compétent** (`A5`).
5. **Tester les réactions et la persistance de session (45 s) :**
   Cliquer sur **Aimer / Insister** (`A2`). Fermer complètement l'application depuis le gestionnaire de tâches, la rouvrir : votre session reste active automatiquement.
6. **Tester le mode hors ligne (`B8`) (30 s) :**
   Couper le Wi-Fi, créer un signalement (enregistré dans la file locale via Menu ☰ -> **File d'attente hors-ligne**), réactiver le Wi-Fi et appuyer sur **Synchroniser maintenant**.
