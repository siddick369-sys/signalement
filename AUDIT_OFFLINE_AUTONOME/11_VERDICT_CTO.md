# 11 — VERDICT CTO FINAL

## 1. Réponses directes aux 10 questions

1. **Peut-on rendre l'APK totalement autonome ?**  
   **Oui techniquement** (sauf les tuiles visuelles OpenStreetMap qui requièrent Internet pour le téléchargement de carte, bien que GPS et marqueurs fonctionnent hors ligne).
2. **Peut-on conserver toutes les fonctionnalités B1 à B8 ?**  
   **B1, B2, B3, B4, B6, B7 (GPS/marqueurs) : Oui.** **B5 (HTTP/REST distant) et B8 (synchronisation serveur réelle) : Non en pur autonome**, car sans serveur distant il n'y a ni requête réseau réelle ni synchronisation distante.
3. **Peut-on conserver A2, A4 et A5 ?**  
   **Oui intégralement** en SQLite local (table `local_reactions` + `SERVICE_MAP` Dart).
4. **Peut-on conserver les 12 composants RSI 2 ?**  
   **Oui comme pipeline modulaire local** en conservant leurs contrats et responsabilités, mais **pas en tant que vrais microservices réseau**.
5. **Quelles fonctionnalités perdront leur véritable dimension client-serveur ?**  
   **B5 (HTTPS/REST JSON)**, **B4 (authentification certifiée par serveur distant)**, **B8 (synchronisation distante)** et la séparation réseau des **12 microservices RSI 2**.
6. **Peut-on conserver les données SQLite actuelles ?**  
   **Oui**, via une migration `onUpgrade` v2 -> v3 non destructive dans `B2SqliteDb`.
7. **Quels composants doivent être remplacés (ou adaptés par interface) ?**  
   `AuthHttpClient` (ou ajout d'un `LocalAuthService`), les appels HTTP directs de `SignalementsProvider`, `B1CreateForm` (sauvegarde locale directe + copie photo durable), et le calcul serveur de `A2`/`A5`.
8. **Quelle est la complexité réelle de la migration ?**  
   **Moyenne à élevée (~7 h 30 à 11 h)** pour un travail propre, sécurisé et re-testé sur téléphone vierge.
9. **Quel est le risque de régression ?**  
   **Élevé à court terme** si réalisée dans l'urgence avant 16 h (risques sur `AuthSessionProvider`, SQLite natif, chemins photos et tests existants).
10. **L'APK autonome est-il une meilleure solution que l'hébergement pour cet examen ?**  
    **Si le professeur teste seul chez lui sans ordinateur ni serveur hébergé : oui pour l'utilisabilité, mais avec une perte pédagogique majeure sur RSI/RT/B5/B8.** Un hébergement cloud léger (ex. Render/Railway/VPS) préserverait B5, B8 et RSI 1/2/3 à 100 %, tandis qu'une migration offline-first sacrifie la dimension réseau réelle.

---

## 2. Verdict global

> **VERDICT : `FEASIBLE WITH PEDAGOGICAL LIMITATIONS`**

---

## 3. Recommandation stratégique

> **Recommandation : Option B — Architecture hybride avec fonctionnement local prioritaire (adaptateur distant / local)** *(si le délai le permet et si le professeur teste absolument sans serveur)*, **OU Option C (conservation client-serveur avec backend accessible)** si la soutenance évalue principalement **RSI (réseau, HTTPS, JWT) et RT**.

**Justification :**
- **Pourquoi pas A (100 % local pur supprimant le backend) :** supprimer Flask détruit la démonstration réelle de **B5 (HTTP/HTTPS)**, **B8 (synchro serveur)**, **RSI 1 (TLS)** et des **12 microservices RSI 2**, qui sont au cœur du sujet imposé au groupe RSI 2.
- **Pourquoi B (Hybride Local-First avec fallback/adaptateur autonome) est le meilleur compromis si le professeur teste seul :** l'application fonctionne immédiatement sur un téléphone vierge grâce au seed SQLite local et à `LocalAuthService`/`LocalSignalementService`, tout en conservant les contrats JSON, `SecureHttp` et la vraie synchronisation vers Flask dès qu'un serveur est joignable.
- **Attention délai (16 h aujourd'hui) :** à ~3 h de la remise, lancer une refonte offline complète comporte un risque élevé de régression ; il est fortement recommandé de ne déclencher la migration que si l'équipe décide explicitement d'assumer le chantier M1–M4 et sa recette complète sur appareil vierge.
