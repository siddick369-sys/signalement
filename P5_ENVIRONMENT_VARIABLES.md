# P5 — Variables d'Environnement Render Production

**Important :** Aucun secret n'est stocké dans ce rapport ni dans Flutter.

| Variable | Obligatoire | Valeur attendue | Effet si absente en production |
|---|---|---|---|
| `APP_ENV` | Oui | `production` | Active le mode dev si `DATABASE_URL` et `RENDER` aussi absents. |
| `SEED_DEMO_DATA` | Recommandée | `0` | Déjà forcé à `0` si `IS_PRODUCTION` est vrai. |
| `DATABASE_URL` | Oui | URI PostgreSQL Pooler Supabase (`chbvbarvwxnlmwymavft`) | Baisse en SQLite local (inadapté à Render éphémère). |
| `JWT_SECRET_KEY` | Oui | Clé aléatoire >= 32 octets | Génère un secret temporaire (invalide les JWT à chaque redémarrage). |
| `SECRET_KEY` | Oui | Clé Flask aléatoire distincte >= 32 octets | Retombe sur `JWT_SECRET_KEY`. |
| `SUPABASE_URL` | Oui | `https://chbvbarvwxnlmwymavft.supabase.co` | Désactive Supabase Storage privé. |
| `SUPABASE_SERVICE_ROLE_KEY` | Oui | Clé `service_role` Supabase (côté serveur uniquement) | Désactive Supabase Storage privé. |
| `SUPABASE_STORAGE_BUCKET` | Oui | `signalements-photos` | Défaut déjà `signalements-photos`. |
| `ALLOWED_HOSTS` | **Oui (bloquant P4-R1)** | `<service-render>.onrender.com` *(selon URL Render réelle)* | **Refus de démarrage (`RuntimeError`)** depuis P4.10. |
| `CORS_ALLOWED_ORIGINS` | Si Web utilisé | Liste d'origines HTTPS séparées par virgules (ou vide si mobile pur) | Si vide : aucun en-tête CORS `*` émis (mobile natif OK, navigateurs tiers bloqués). |
