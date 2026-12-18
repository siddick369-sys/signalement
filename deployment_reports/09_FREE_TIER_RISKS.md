# 09 — ANALYSE DES LIMITES DES OFFRES GRATUITES (RENDER & SUPABASE)

---

## 1. Render (Web Service Docker — Plan Free)
- **Mise en veille automatique :** après **15 minutes d'inactivité**, l'instance gratuite Render s'endort.
- **Cold start (temps de réveil) :** la première requête après mise en veille peut prendre **30 à 60 secondes** (voire davantage avec conteneur Docker).
  - **Impact UX critique :** les requêtes Flutter avec un timeout trop court (`3s`–`6s`) échoueraient pendant le réveil de Render et feraient croire au professeur que le serveur est en panne.
  - **Contre-mesure dans Flutter :** distinguer au démarrage le réveil (*waking up*) d'une absence d'Internet, informer clairement l'utilisateur dans la fenêtre d'accueil (*« Le serveur cloud est en cours de réveil (quelques secondes)… »*), utiliser des timeouts adaptés (`12–20s` pour le réveil initial / bouton *Réessayer*), et éviter les rafales de requêtes parallèles.
- **Disque éphémère :** aucune donnée persistante ne doit reposer sur le système de fichiers du conteneur (SQLite local interdit en production -> PostgreSQL Supabase ; dossier `uploads/` interdit en production -> Supabase Storage).
- **Ressources CPU/RAM limitées (512 Mo RAM sur Free) :** configurer Gunicorn sobrement (`--workers 2 --threads 4 --timeout 60`).

---

## 2. Supabase (Plan Free)
- **Stockage base PostgreSQL :** limite de **500 Mo** (largement suffisant pour l'examen et plusieurs milliers de signalements).
- **Supabase Storage :** limite gratuite typique de **1 Go** de stockage fichiers et quota de bande passante mensuel limité — limiter les uploads à `10 Mo` max et supprimer les images lors d'un `DELETE` signalement protège le quota.
- **Mise en pause pour inactivité :** un projet Supabase gratuit peut être **mis en pause après 7 jours d'inactivité** (sans problème pour la remise d'aujourd'hui 18/12/2026, mais à vérifier avant toute soutenance ultérieure).
- **Connexions PostgreSQL :** utiliser un pool limité ou des connexions propres (`psycopg_pool` avec `max_size` modéré ou ouverture/fermeture propre via context manager, compatible avec le Supavisor Session/Transaction Pooler si utilisé).
- **Sauvegardes :** pas de sauvegarde automatique avancée (PITR) incluse sur le plan gratuit ; prévoir un export SQL manuel si des données importantes sont saisies.
