# GUIDE DE DÉPLOIEMENT MANUEL SUR RENDER (BACKEND FLASK DOCKER)

> **Important :** Render ne dispose pas de MCP ici ; ce guide te permet de déployer le backend en 5 minutes dès que Supabase aura été créé et migré.

---

## 1. Préparer un dépôt Git propre (sans secrets ni APK)

Le dossier `projet_signalement_urbain` n'étant pas encore initialisé en dépôt Git :
1. Créer un dépôt privé ou public sur **GitHub** (ex. `signalement-urbain-backend`).
2. Initialiser Git dans `projet_signalement_urbain/` avec un `.gitignore` excluant :
   - `.env`, `*.db`, `backend_api/uploads/`, `mobile_app_flutter/build/`, `*.apk`, `.signalement_tls/`.
3. Pousser le code sur la branche `main` (vérifier qu'aucun fichier `.env` ou clé privée n'est suivi).

---

## 2. Créer le Web Service sur Render

1. Se connecter sur **https://dashboard.render.com**.
2. Cliquer sur **New +** -> **Web Service**.
3. Sélectionner ton dépôt Git connecté et la branche **`main`**.
4. Configurer les paramètres généraux :
   - **Name :** `signalement-urbain-api` *(ou le nom de ton choix)*
   - **Region :** **Frankfurt (EU Central)** *(recommandé pour être proche de Supabase Paris `eu-west-3`)*
   - **Root Directory :** `backend_api`
   - **Language / Runtime :** `Docker`
   - **Dockerfile Path :** `Dockerfile` *(automatique dans `backend_api`)*
   - **Instance Type :** `Free`
5. Configurer le Health Check :
   - **Health Check Path :** `/health`

---

## 3. Configurer les variables d'environnement Render

Dans l'onglet **Environment** du Web Service Render, ajouter exactement les variables suivantes :

| Variable | Description | Valeur à renseigner |
|---|---|---|
| `APP_ENV` | Active le mode production | `production` |
| `SEED_DEMO_DATA` | Empêche la création de données/comptes démo en prod | `0` |
| `DATABASE_URL` | URI PostgreSQL Supabase (Session/Transaction Pooler ou Direct) | *(Secret — fourni par Supabase)* |
| `JWT_SECRET_KEY` | Clé aléatoire ≥ 32 octets pour signer les JWT | *(Secret — générer `python -c "import secrets; print(secrets.token_hex(32))"`) * |
| `SECRET_KEY` | Clé secrète Flask | *(Même valeur ou autre secret 32+ octets)* |
| `SUPABASE_URL` | URL HTTPS du projet Supabase | `https://<PROJECT_REF>.supabase.co` |
| `SUPABASE_SERVICE_ROLE_KEY` | Clé privilégiée backend pour le bucket Storage privé | *(Secret — Project Settings -> API -> `service_role`)* |
| `SUPABASE_STORAGE_BUCKET` | Nom du bucket privé des photos | `signalements-photos` |
| `ALLOWED_HOSTS` | Nom d'hôte Render autorisé | `<ton-service>.onrender.com` |
| `CORS_ALLOWED_ORIGINS` | Origines web autorisées (laisser vide si Android seul) | *(Optionnel — ex. `https://ton-web.app`)* |
| `PORT` | Port d'écoute HTTP | *(Géré automatiquement par Render)* |

> ⚠️ **Ne jamais mettre de vraies valeurs secrètes dans Git ou dans Flutter.**

---

## 4. Déployer et récupérer l'URL publique

1. Cliquer sur **Deploy Web Service**.
2. Suivre l'onglet **Logs** jusqu'à voir Gunicorn démarrer sur `0.0.0.0:$PORT`.
3. Tester dans ton navigateur : `https://<ton-service>.onrender.com/health` (doit répondre `{"status":"ok","mode":"production"}`) puis `/ready` (`{"status":"ready"}`).
4. **Copier l'URL publique `https://<ton-service>.onrender.com`** et me la communiquer afin que je lance les tests publics (Phase 10) et compile l'APK final `Signalement_Urbain_Final_Online.apk`.

---

## Checklist rapide avant déploiement
- [ ] Projet Supabase créé (`eu-west-3`) et migration `001_init_supabase.sql` appliquée
- [ ] Bucket privé `signalements-photos` créé dans Supabase Storage
- [ ] Variables d'environnement saisies sur Render (aucun secret dans Git)
- [ ] `/health` et `/ready` retournent `200 OK`
