# Guide Code & Oral Complet — Kratos (Étape 08 RSI 2 + Intercepteur HTTP & Upload Auth)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 08) :** Construction et injection transparente de l'en-tête HTTP **`Authorization: Bearer <token>`** (`AuthorizedHttpClient`).
* **Module Socle Commun :** Client réseau authentifié pour les requêtes JSON (`post`, `get`) et **l'upload multipart authentifié des photos (`uploadMultipart`)** (B4 + B5 + B6).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Kratos**.  
> Mon rôle est de sécuriser toutes les requêtes HTTP sortantes depuis Flutter via mon intercepteur `AuthorizedHttpClient` (`auth_interceptor.dart`).  
>  
> Au lieu de réécrire manuellement les en-têtes dans chaque écran, j'expose un getter `headers` qui ajoute automatiquement `Content-Type: application/json`, `Accept: application/json` et **`Authorization: Bearer <token>`** selon la RFC 6750 dès qu'une session est active. J'ai aussi ajouté `uploadMultipart()` qui injecte le même en-tête `Bearer` dans `http.MultipartRequest` pour sécuriser l'envoi des photos vers `/api/upload`, protégé côté serveur par `@require_auth`. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Intercepteur HTTP Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Kratos/auth_interceptor.dart` | `AuthorizedHttpClient` (L.9-62), `headers` (L.15-24), `post()` (L.34-40), `get()` (L.42-47), `uploadMultipart()` (L.50-61) |
| Appel dans Formulaire B1 + Upload | `mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart` | `client = AuthorizedHttpClient(token: auth.token)` (L.201), `client.uploadMultipart(...)` (L.221), `client.post(...)` (L.268) |
| Injection sur DELETE & Réactions A2 | `mobile_app_flutter/lib/providers/signalements_provider.dart` | `deleteSignalement()` (L.148-165), `reactToSignalement()` (L.168-199) |
| Backend démo Header | `backend_api/microservices_rsi2/08_Kratos/auth_header_injector.py` | `build_header()` (L.10-39) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Que contient l'en-tête HTTP si l'utilisateur n'est pas connecté ? »**  
   *Réponse :* Montrer `auth_interceptor.dart` L.20 : `if (token != null && token!.isNotEmpty)` est faux, donc la clé `Authorization` n'est pas ajoutée. Le serveur renverra `401 Unauthorized` sur les routes protégées.
2. **« Pourquoi avoir sécurisé `/api/upload` avec `uploadMultipart()` ? »**  
   *Réponse :* Avant notre audit, `/api/upload` était public et permettait à un anonyme d'envoyer des fichiers sur le serveur. Avec `uploadMultipart()` + `@require_auth` (`main_server.py` L.422), seul un utilisateur authentifié peut téléverser des photos.
3. **« Pourquoi y a-t-il un espace entre `Bearer` et `$token` ? »**  
   *Réponse :* C'est la syntaxe stricte de la RFC 6750 (`Bearer <credentials>`), vérifiée côté serveur par `auth.startswith("Bearer ")` et `auth[7:].strip()` (`main_server.py` L.203-205).
