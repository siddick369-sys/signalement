# P7_DEPLOYMENT_GUIDE — Guide de déploiement manuel et variables d'environnement

## 1. Variables d'environnement Render
| Variable | Obligatoire | Rôle |
|---|---|---|
| `APP_ENV=production` | Oui | Active le mode strict production |
| `SEED_DEMO_DATA=0` | Oui | Désactive les données de démo |
| `DATABASE_URL` | Oui | **URI Transaction Pooler** Supabase (port `6543`, IPv4) |
| `JWT_SECRET_KEY` / `SECRET_KEY` | Oui | Signatures JWT et Flask |
| `SUPABASE_URL` | Oui | URL projet Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Oui | Accès serveur Storage privé (jamais dans Flutter/Git) |
| `SUPABASE_STORAGE_BUCKET` | Oui | `signalements-photos` |
| `ALLOWED_HOSTS` | Oui | `signalement-urbain-api.onrender.com` |
| `CORS_ALLOWED_ORIGINS` | Si client Web | Origines explicites sans `*` |
| `TURNSTILE_SECRET_KEY` | Optionnel | Active la vérification anti-bot Cloudflare Turnstile côté serveur |
| `FCM_PROJECT_ID` / `FCM_ACCESS_TOKEN` | Optionnel | Active l'envoi réel de notifications Push FCM HTTP v1 |

## 2. Ordre de mise en production (manuel)
1. Corriger `DATABASE_URL` sur Render avec le **Transaction Pooler** (IPv4, port `6543`).
2. Vérifier `GET https://signalement-urbain-api.onrender.com/ready` → `200 {"status":"ready"}`.
3. Appliquer `backend_api/migrations/006_p7_features.sql` sur Supabase Production (après sauvegarde logique si des données réelles existent).
4. Commiter et pousser le code validé sur `main`, puis déclencher **Manual Deploy** sur Render.
5. Recompiler et installer l'app sur le Redmi 13C :
   `flutter run -d YLZ9WSN7XG9P7XFI --flavor secureHttps --dart-define=API_BASE_URL=https://signalement-urbain-api.onrender.com`
