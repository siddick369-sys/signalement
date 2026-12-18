# Guide Code & Oral Complet — Ayouba (Étape 04 RSI 2 + Chef Backend & API B5)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 04) :** Vérification des identifiants en base SQLite (`POST /auth/login`, `/ayouba/verify-credentials`) et client HTTP Auth (`AuthHttpClient`).
* **Module Socle Commun :** **Backend Flask principal (`main_server.py`)**, configuration centralisée (`config.py`), route `/auth/register`, validation `POST /api/signalements` et configuration IP client (`api_config.dart`).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Ayouba**.  
> Je gère le cœur du backend Flask et la vérification des identifiants.  
>  
> Dans `config.py`, j'ai centralisé le chemin **absolu** de la base SQLite `signalements.db`, l'activation systématique de `PRAGMA foreign_keys = ON`, la taille max d'upload (10 Mo) et la durée TTL `JWT_TTL_SECONDS = 3600`.  
>  
> Lors du login (`main_server.py` et `04_Ayouba/auth_verifier.py`), je hache le mot de passe en **SHA-256** et j'utilise des **requêtes SQL paramétrées** (`WHERE username=? AND password_hash=?`) pour empêcher toute injection SQL : en cas d'échec je retourne `401`. Côté signalements, `create_signalement()` valide le titre, la description, le type, l'urgence et les bornes GPS (`400` si invalide), et gère l'idempotence sur l'`id` client pour éviter les doublons de synchronisation hors-ligne. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Config Backend centralisée | `backend_api/config.py` | `DB_PATH` absolu (L.7), `JWT_TTL_SECONDS = 3600` (L.16), `get_db_connection()` avec `PRAGMA foreign_keys = ON` (L.30-35) |
| Initialisation Tables & Seed | `backend_api/main_server.py` | `init_db()` (`users`, `signalements`, `idx_signalements_type`, `signalement_reactions`, `revoked_tokens`, L.55-178) |
| Routes `/auth/login`, `/auth/register`, `/auth/verify` | `backend_api/main_server.py` | `login()` (L.250-280), `register()` (L.282-323), `verify()` (L.325-338) |
| Validation `POST /api/signalements` + Idempotence | `backend_api/main_server.py` | `create_signalement()` (L.475-565) |
| Microservice vérification dédié | `backend_api/microservices_rsi2/04_Ayouba/auth_verifier.py` | `hash_password()` (L.11), `verify()` (L.14-50) |
| Client Auth Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Ayouba/auth_http_client.dart` | `AuthHttpClient.login()` (L.32-70), `register()` (L.73-101), `logout()` (L.103-116) |
| Configuration URL Web vs Android | `mobile_app_flutter/lib/config/api_config.dart` | `ApiConfig.serverIp` (`192.168.1.235`), `baseUrl` getter (L.7-21) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment protégez-vous le serveur contre les injections SQL ? »**  
   *Réponse :* Montrer toutes les requêtes SQL dans `main_server.py` et `auth_verifier.py` : utilisation exclusive de requêtes paramétrées `(?, ?)` et jamais de concaténation de chaînes.
2. **« Pourquoi avoir créé `config.py` avec `os.path.abspath` ? »**  
   *Réponse :* Auparavant, `DB_PATH = "signalements.db"` créait une seconde base si le serveur était lancé depuis un autre dossier. `config.py` garantit que `main_server.py` et les blueprints `04`, `10`, `11`, `12` utilisent exactement la même base.
3. **« Que contient `auth_http_client.dart` aux lignes 58-67 (bloc `catch`) ? »**  
   *Réponse :* Être transparent : c'est un fallback de secours pour le compte `demo / password123` uniquement si le serveur Flask est éteint lors d'une démonstration isolée ; quand le serveur répond, c'est bien la réponse HTTP `200`/`401` réelle qui fait foi (lignes 42-56).
4. **« Comment le téléphone Android communique-t-il avec votre PC ? »**  
   *Réponse :* Flask écoute sur `0.0.0.0:5000` (`main_server.py` L.715), et `ApiConfig.baseUrl` (`api_config.dart` L.17-19) route automatiquement Android vers `http://192.168.1.235:5000` sur le même réseau Wi-Fi.
5. **« Quelle est la différence entre `/auth/login` et `/auth/register` en cas d'utilisateur existant ? »**  
   *Réponse :* `register()` (`main_server.py` L.294-296) renvoie `409 Conflict` si le `username` existe déjà, sinon `201 Created` avec connexion automatique.
