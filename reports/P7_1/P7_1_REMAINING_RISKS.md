# P7_1_REMAINING_RISKS — Risques résiduels et actions pré-production

| Gravité | Risque / Anomalie | Impact | Action requise avant / après mise en production |
|---|---|---|---|
| **Bloquante (Config Render)** | `DATABASE_URL` directe IPv6 sur Render (`Network is unreachable`) | Toutes les routes DB renvoient `500`/`503` sur Render tant que l'URI n'est pas changée. | Remplacer `DATABASE_URL` dans Render par l'URI **Transaction Pooler** IPv4 (port `6543`) et vérifier `GET /ready` → `200`. |
| **Élevée** | Token `FCM_ACCESS_TOKEN` statique (expire après 1h) + absence SDK FCM Android | Notifications Push système indisponibles application fermée après 1h ou sans config Android. | Remplacer par `google-auth` + `FCM_SERVICE_ACCOUNT_JSON` côté backend et intégrer `firebase_messaging` + `google-services.json` côté Android. |
| **Moyenne** | `check_user_active_status` fail-open sur exception DB générique (`p7_features.py:202`) | Une panne DB transitoire pourrait laisser passer un compte suspendu si elle ne renvoie pas déjà `500` ailleurs. | Restreindre le `except` aux seules erreurs SQL de colonne absente. |
| **Moyenne** | Conteneur local testé en **PostgreSQL 16.15** (`postgres:17-alpine` bloqué au pull) | Légère différence de version mineure vs `17.12` Supabase Production (syntaxes DDL/SQL standard compatibles). | Vérifier les 5 migrations lors de la mise en production autorisée. |
| **Faible** | Re-demande de chat possible immédiatement après `rejected` ; rate limiting par worker (`--workers 2`) | Risque mineur de sollicitations répétées (mitigé par le blocage) et seuil effectif 2× sur Render Free. | Ajouter un cooldown 24h post-rejet si besoin ; acceptable en Free Tier. |
