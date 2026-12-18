# 07 — BRIEF D'AMÉLIORATION DESTINÉ À CLAUDE

## 1. Contexte & Public cible
- **Contexte :** Examen universitaire (remise le **18 décembre 2026 à 16 h**), projet « **Signalement Urbain** » (Travaux Pratiques GLO / RSI / RT — Ville cible : Ngaoundéré, Cameroun).
- **Public cible :** Professeur / jury évaluateur qui souhaite comprendre rapidement le projet **et installer l'APK pour le tester lui-même**.
- **Longueur idéale :** **6 à 9 pages** (couverture comprise), style technologique universitaire sobre (bleu nuit, bleu professionnel, blanc, turquoise), aéré, sans longs pavés de texte ni listes de chemins de fichiers dans le corps principal.

## 2. Règles strictes à ne JAMAIS enfreindre
1. **Effectif exact (12 membres actifs) :**
   - **Fayza Nabila Mohamed** ne fait **plus partie** du groupe : ne jamais la citer comme membre actif.
   - **Ita Prosper Igor** (`Ita`) et **Tibokbe Ndomga Wilfreid** (nouveau membre en binôme 50/50 avec **Moubeke**) font bien partie des **12 membres actifs**.
   - **Moubeke** : nom de famille non présent dans le dépôt -> laisser explicitement « *(Nom complet à compléter)* » si non fourni par l'utilisateur.
   - **Établissement** : non présent dans le dépôt -> laisser explicitement « *[À compléter]* » si non fourni.
2. **Hiérarchie des contributions :**
   - **1er niveau :** **Aboubakar Ibrahim Siddick** (contributeur principal : écrans connexion/inscription, menu Drawer, intégration transversale et Release Candidate).
   - **2e niveau :** **Kapseu Kengne Felicite Edena** (deuxième contributrice : validation client, pagination B3, contrôles et tests).
   - **Fusion Maryam / Faiza :** l'ancien périmètre jetons/accès est fusionné sous **Tala Maryam Ousmanou** (avec **Ango Mengame Julien Aimé** sur le TTL/expiration).
   - **Binôme 50 % / 50 % :** **Moubeke** (50 %) et **Tibokbe Ndomga Wilfreid** (50 %) sur la création B1 et la gestion des photos.
3. **Honnêteté technique absolue :**
   - L'APK remis (`Signalement_Urbain_Final.apk`, package `com.example.signalement_urbain.localhttp`) utilise **`local_http`** (HTTP sur LAN/Hotspot, avec IP configurable dans **Menu ☰ -> IP du serveur (Hotspot)**), tandis que **`secure_https`** (TLS avec CA locale) existe comme variante séparée. Ne jamais prétendre que l'APK remis est en HTTPS.
   - Le professeur **ne peut pas** tester les fonctions serveur (login, liste initiale, création serveur, upload, réactions, synchro) avec l'APK isolé sans le PC backend sur le même Wi-Fi / Hotspot.
   - Compte démo documenté : `demo` / `password123`.
   - Ne pas inventer A1, A3, A6–A10 (non implémentées) ni prétendre que la caméra/GPS/mode avion ont été certifiés sur le téléphone si seuls l'installation et le lancement ont été vérifiés sur Redmi 13C.

---

## 3. Prompt prêt à copier-coller dans Claude

```text
Tu es directeur éditorial et architecte logiciel. Voici notre dossier technique de référence vérifié pour l'examen universitaire du projet « Signalement Urbain » (à rendre le 18 décembre 2026).

Ta mission : améliorer la mise en page, la clarté rédactionnelle et la qualité graphique pour produire un document PDF/HTML universitaire premium de 7 à 9 pages, tout en respectant STRICTEMENT les faits techniques suivants :

1. Effectif officiel : 12 membres actifs (Fayza Nabila Mohamed ne fait plus partie du groupe ; ne la mentionne pas).
   - Contributeur principal (#1) : ABOUBAKAR IBRAHIM SIDDICK.
   - Deuxième contributrice (#2) : KAPSEU KENGNE FELICITE EDENA.
   - Binôme 50% / 50% sur Création B1 + Médias : MOUBEKE (50%) et TIBOKBE NDOMGA WILFREID (50%).
   - Autres membres actifs : NGUECHE NJOUJIP TOKO STEVY ARNAUD (RSI 3 Keystore + SQLite B2), AYOUBA BOUBAKARY (Auth backend + Config), TALA MARYAM OUSMANOU (Visiteur, Carte B7 & périmètre jetons fusionné), ANGO MENGAME JULIEN AIMÉ (TTL/Expiration JWT), AKOUAKENG FOZAP CRATOS (Intercepteur Authorization), SAKINATOU YAYA (Middleware JWT + Images B6), ITA PROSPER IGOR (Logout/Révocation + Hors-ligne B8), MAHAMAT ADOUM HASSAN ANNOUR (Avancées A2/A4/A5 + Tests).
2. Ne mentionne pas de noms de fichiers techniques longs dans le texte principal (utilise les noms métier et responsabilités).
3. Ne prétends jamais que l'APK remis utilise HTTPS : l'APK remis (Signalement_Urbain_Final.apk) est configuré en mode local_http pour la simplicité de démonstration sur Wi-Fi/Hotspot (tout en mentionnant que la variante secure_https existe dans le projet).
4. Indique honnêtement que le professeur a besoin du PC serveur Flask sur le même Wi-Fi/Hotspot pour tester les fonctionnalités connectées, et intègre tel quel le guide « Comment tester notre application en moins de 5 minutes » avec le compte démo (demo / password123).
5. Ne rajoute aucune fonctionnalité absente (A1, A3, A6-A10 ne sont pas implémentées) et distingue clairement CODE, AUTOMATED (Backend 8/8 HTTP & 10/10 HTTPS, Flutter 18/18 PASS) et DEVICE (installé et lancé sur Redmi 13C, parcours interactif terrain à valider en live).

Garde un ton universitaire sobre, précis, sans exagération commerciale, avec une palette bleu nuit (#0D2B52), bleu (#1976D2), blanc et accents turquoise (#00897B).
```
