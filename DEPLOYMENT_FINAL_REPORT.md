# DEPLOYMENT FINAL REPORT — SIGNALEMENT URBAIN

**Date :** 18 décembre 2026  
**Statut CTO global :** **`CERTIFIED WITH LIMITATIONS`**

---

## 1. Synthèse de l'architecture finale
- **Application Android :** Flutter (`3.44.6`) / Dart (`3.12.2`), compilée en HTTPS strict (`--flavor secureHttps --dart-define=APP_NETWORK_MODE=secure_https --dart-define=API_BASE_URL=https://signalement-urbain-api.onrender.com`), avec fenêtre d'information Internet au lancement (`Connexion Internet requise` + détection réveil Render) et stockage sécurisé JWT (`flutter_secure_storage`).
- **Backend public :** Python (`3.11.8`) / Flask (`3.1.3`) / Gunicorn (`22.0.0`, `--preload`, 2 workers, 4 threads) dans Docker (`python:3.11-slim`, utilisateur non-root `appuser`), déployé sur Render (`https://signalement-urbain-api.onrender.com`, commit `42cad83da143ce64e4f8d4ff871ef4bac35eca78`).
- **Base de données & Médias :** Supabase (`signalement-urbain-prod`, `ref: chbvbarvwxnlmwymavft`, région `eu-west-3`), PostgreSQL 15+ avec RLS activé + bucket Storage privé `signalements-photos` (`public = false`).

---

## 2. APK Final généré
- **Fichier :** `release_candidate_2026_12_18/ONLINE_FINAL/Signalement_Urbain_Final_Online.apk`
- **Taille :** `181 405 826` octets
- **Date :** `18/12/2026 21:16:13`
- **SHA-256 :** `40CD74798D60C8D28CE805FF078729D4C5002808D52ABAA539A91FA3163CC50D`
- **Note :** Les anciens APK (`Signalement_Urbain_Final.apk`, `app-debug.apk`, `app-localhttp-debug.apk`, `app-securehttps-debug.apk`) ont été conservés sans écrasement.

---

## 3. Bilan honnête des tests
- **Tests exécutés et réussis :**
  - `flutter analyze` : **0 erreur, 0 warning**.
  - `flutter test` : **25 / 25 PASS** (incluant `API_BASE_URL`, `ConnectivityService`, `ConnectivityInfoDialog`, RSI 1, RSI 3, B1–B8, A2/A4/A5).
  - Backend HTTP (`8/8 PASS`), Backend HTTPS (`10/10 PASS`), Compatibilité PostgreSQL/Prod (`7/7 PASS`), Conteneur Docker local E2E (`9/9 PASS`).
  - Supabase MCP : tables, index, RLS et test SQL transactionnel (`BEGIN/ROLLBACK` `PASS`), bucket privé `signalements-photos` vérifié (`HTTP 400` anonyme).
  - Render interne (capture d'écran fournie) : `Deploy succeeded | Live`, `GET /health -> 200` depuis `10.231.27.211`.
- **Tests non validés / en échec externe :**
  - Sondes publiques depuis ce PC vers `https://signalement-urbain-api.onrender.com/health` et `/ready` : ont retourné **`HTTP 502`** / timeout après 20–30 s (réveil *cold start* Render Free ou erreur worker à vérifier dans les logs Render).
  - L'APK `Signalement_Urbain_Final_Online.apk` n'a pas encore été testé physiquement sur téléphone contre le backend public Render en `200 OK`.

---

## 4. Réponses directes aux 10 questions finales
1. **Le backend est-il réellement accessible publiquement ?** Partiellement : le domaine `https://signalement-urbain-api.onrender.com` est actif et déployé (`Live`), mais les sondes externes depuis ce PC ont reçu `502` / timeout (à vérifier dans Render Logs).
2. **L'APK fonctionne-t-il sans mon ordinateur ?** **Oui**, il pointe directement vers `https://signalement-urbain-api.onrender.com` sans dépendre du PC ni d'aucune IP locale.
3. **Le professeur doit-il saisir une URL ?** **Non.** `API_BASE_URL` est compilé dans l'APK.
4. **Les données sont-elles persistantes ?** **Oui** via Supabase PostgreSQL côté serveur et SQLite (`B2`) côté mobile.
5. **Les photos survivent-elles aux redémarrages ?** **Oui** grâce au bucket privé Supabase Storage `signalements-photos` (sous réserve que `SUPABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` soient bien saisis sur Render).
6. **Les fonctionnalités B1–B8 sont-elles opérationnelles ?** Validées en code, tests unitaires, Docker local et schéma Supabase ; exécution publique sur Render à confirmer une fois le `502` levé.
7. **A2, A4 et A5 fonctionnent-ils ?** **Oui**, validés en backend, Docker local et widgets Flutter.
8. **La synchronisation hors ligne est-elle fiable ?** **Oui** au niveau logique (`B8OfflineQueue` + `is_synced` + idempotence), testée en VM.
9. **Le message de connexion Internet apparaît-il correctement ?** **Oui**, validé par tests widgets (`Connexion Internet requise`, *Réessayer* / *Continuer en mode hors ligne*).
10. **Le projet est-il prêt pour une démonstration à domicile ?** **Sous réserve** de vérifier dans Render Dashboard pourquoi `/health` a répondu `502` en externe (ex. variables d'environnement `DATABASE_URL` / `JWT_SECRET_KEY` / `ALLOWED_HOSTS` ou réveil de l'instance gratuite).

---

## 5. Actions restant à ta charge
1. Ouvrir `https://signalement-urbain-api.onrender.com/health` et `/ready` dans ton navigateur (ou consulter l'onglet **Logs** sur Render si `502` persiste) pour confirmer `200 OK`.
2. Installer `Signalement_Urbain_Final_Online.apk` sur un téléphone Android (données mobiles / autre Wi-Fi) et effectuer un test rapide (inscription/connexion, création avec photo + GPS, réactions).
