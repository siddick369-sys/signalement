# 04 — GUIDE D'INSTALLATION ET AUDIT D'ACCÈS PROFESSEUR

## 1. Installation de l'APK sur téléphone Android
1. Copier **`Signalement_Urbain_Final.apk`** sur le téléphone Android (Android 7.0 minimum / API 24).
2. Ouvrir le fichier APK et autoriser l'installation depuis cette source.
3. Permissions déclarées dans l'APK : `INTERNET`, `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`.

---

## 2. Audit critique de l'accès depuis le téléphone du professeur

- **Le backend est-il sur Internet ?** **Non.** Le serveur Flask et SQLite (`signalements.db`) tournent en local sur le PC de développement (port `5000`).
- **Une IP locale est-elle codée en dur ?** Une valeur par défaut (`192.168.1.235`) existe dans `ApiConfig.serverIp`, mais elle est **modifiable directement dans l'application** (Menu burger ☰ -> **IP du serveur (Hotspot)**) sans recompiler l'APK.
- **Ce qui fonctionne sans PC (hors connexion) :**
  - Ouverture de l'app, navigation visiteur, consultation des données déjà en cache SQLite (`B2`), création d'un signalement en file d'attente locale (`B8`).
- **Ce qui nécessite le PC serveur actif sur le même réseau Wi-Fi / Hotspot :**
  - Connexion / Inscription (`B4`), chargement serveur (`B3`), upload de photos (`B6`), création serveur (`B1`), réactions (`A2`), synchronisation (`B8`).

---

## 3. Procédure de démarrage pour la démonstration (PC + Téléphone)
1. Connecter le PC et le téléphone au **même Wi-Fi ou Point d'accès mobile**.
2. Sur le PC, relever l'adresse IPv4 (`ipconfig`) et démarrer le backend en HTTP local :
   ```powershell
   cd c:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\backend_api
   $env:APP_NETWORK_MODE = "local_http"
   python main_server.py
   ```
3. Sur le téléphone, ouvrir **Menu (☰) -> IP du serveur (Hotspot)**, saisir l'IPv4 du PC et valider.
4. **Identifiants de démonstration documentés :** utilisateur `demo` / mot de passe `password123` (ou création d'un nouveau compte via **S'inscrire**).
