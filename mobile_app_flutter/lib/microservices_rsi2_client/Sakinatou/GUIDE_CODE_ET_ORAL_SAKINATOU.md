# Guide Code & Oral Complet — Sakinatou (Étape 10 RSI 2 + Middleware & Images B6)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 10) :** Gardienne **Middleware Backend** (`@require_auth` et `10_Sakinatou/auth_middleware.py`) + analyseur de réponse (`ProtectedResponseHandler`).
* **Module Socle Commun :** **Sécurité `/api/upload` & Chargement asynchrone des images (B6)** (`AppPhotoGallery`, réécriture dynamique des URLs).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Sakinatou**.  
> Je suis la douane de sécurité du backend : aucune écriture sensible ne passe sans mon décorateur `@require_auth` (`main_server.py`). À chaque requête, il exécute **4 contrôles** : présence du préfixe `Bearer `, vérification cryptographique HMAC-SHA256, contrôle d'expiration `exp`, et vérification SQLite que le `jti` n'est pas dans `revoked_tokens`. Sinon, il rejette avec **401 Unauthorized**.  
>  
> Je gère aussi la chaîne des **images B6** : sur `/api/upload`, je contrôle les extensions autorisées (`.jpg`, `.png`, `.webp`, `.gif`), le type MIME, la taille max (10 Mo) et génère des URLs dynamiques basées sur `request.host_url` (avec réécriture des anciennes URLs `localhost` dans `GET /api/signalements` pour le téléphone Android). Côté Flutter, `AppPhotoGallery` charge les photos en asynchrone sans bloquer l'écran. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Décorateur Middleware `@require_auth` | `backend_api/main_server.py` | `require_auth()` (L.198-219), `is_token_revoked()` (L.190-196) |
| Microservice Middleware dédié | `backend_api/microservices_rsi2/10_Sakinatou/auth_middleware.py` | `verify_request_auth()` (L.12-37), `verify_header()` (L.39-57) |
| Upload sécurisé & URL dynamique | `backend_api/main_server.py` | `build_upload_url()` (L.411-414), `serve_upload()` (L.418-420), `upload_files()` (L.422-473) |
| Réécriture URLs `localhost` sur GET | `backend_api/main_server.py` | `_rewrite_local_upload()` dans `list_signalements()` (L.397-413) |
| Galerie multi-photos asynchrone (B6) | `mobile_app_flutter/lib/widgets/app_photo_gallery.dart` | `AppPhotoGallery` (L.11-218), `_buildSingleImage()` (`Image.network`, `loadingBuilder`, `errorBuilder`, L.112-156), `_showFullScreenImage()` (L.175-217) |
| Handler de statut Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Sakinatou/response_handler.dart` | `ProtectedResponseStatus`, `ProtectedResponseHandler` (L.7-82) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment empêchez-vous une attaque par traversée de répertoire (`../../`) sur `/uploads/` ou `/api/upload` ? »**  
   *Réponse :* Montrer `main_server.py` L.419 (`os.path.basename(filename)`) et L.439 (`unique_filename = f"{uuid.uuid4().hex}{ext}"`) : les noms originaux ne sont jamais utilisés sur le disque.
2. **« Pourquoi les images chargées sur PC ne s'affichent-elles pas sur téléphone si on laisse `localhost:5000` ? »**  
   *Réponse :* Sur un smartphone Android, `localhost` désigne le téléphone lui-même ! Grâce à `build_upload_url()` (`request.host_url`) et `_rewrite_local_upload()`, le serveur renvoie `http://192.168.1.235:5000/uploads/...`.
3. **« Comment prouvez-vous que le chargement des images ne bloque pas le défilement (B6) ? »**  
   *Réponse :* Montrer `app_photo_gallery.dart` L.137-155 : `Image.network` télécharge en arrière-plan pendant que `loadingBuilder` affiche immédiatement un emplacement avec `CircularProgressIndicator`, et `errorBuilder` affiche un placeholder propre si l'image échoue.
