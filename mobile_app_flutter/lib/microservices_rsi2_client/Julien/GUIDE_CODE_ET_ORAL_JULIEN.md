# Guide Code & Oral Complet — Julien (Étape 06 RSI 2 + Expiration TTL)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 06) :** Gestion de la **durée de validité (TTL)** des jetons JWT, détection d'expiration et compte à rebours temps réel (`TokenCountdown`).
* **Module Socle Commun :** Cohérence du TTL (`3600` secondes) entre le backend et `AuthSessionProvider` (résolution du bug `expires_in: 30` qui coupait la session au bout de 30s).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Julien**.  
> Mon travail garantit que chaque jeton d'accès a une **durée de vie limitée (TTL = 3600 secondes / 1 heure)** et que son expiration est gérée des deux côtés :  
>  
> 1. **Côté Backend :** `generate_token()` (`main_server.py`) fixe le claim `exp` à `iat + 3600s`, et les routes `/auth/login` et `/auth/register` retournent `"expires_in": 3600`. De plus, mon microservice `06_Julien/token_ttl.py` calcule dynamiquement le temps restant et le pourcentage de validité, et capture `jwt.ExpiredSignatureError` si le jeton a expiré.  
> 2. **Côté Flutter :** `AuthSessionProvider` calcule `_expiresAt = DateTime.now().add(Duration(seconds: expiresIn))` et vérifie `isExpired` avant chaque action. Mon widget `TokenCountdown` rafraîchit l'affichage chaque seconde via un `Timer.periodic`. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Microservice TTL Backend | `backend_api/microservices_rsi2/06_Julien/token_ttl.py` | `calculate_ttl()` (L.12-58), `jwt.ExpiredSignatureError` (L.46) |
| TTL `3600` dans Backend principal | `backend_api/config.py` & `backend_api/main_server.py` | `JWT_TTL_SECONDS = 3600` (`config.py` L.16), `expires_in` (`main_server.py` L.270 & 315) |
| Contrôle expiration dans Middleware | `backend_api/main_server.py` | `@require_auth` -> `except jwt.ExpiredSignatureError` (L.215-216) |
| Widget Compte à rebours Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Julien/token_countdown.dart` | `TokenCountdown` (L.10-111), `Timer.periodic` (L.23), `dispose()` (L.29-32) |
| Calcul `isExpired` en session | `mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart` | `isExpired` (L.22-25), `timeRemaining` (L.27-31), `storeToken` (L.34-47) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Attention piège : Dans `token_countdown.dart` ligne 48, pourquoi voit-on `final totalSeconds = 10.0;` ? »**  
   *Réponse honnête et maîtrisée :* Montrer `token_countdown.dart` L.48 : c'est une constante d'échelle utilisée uniquement pour la barre de progression visuelle (`pct = remaining / 10.0`, bornée entre `0.0` et `1.0` par `.clamp`), héritée d'un test rapide. En réalité, la durée de session envoyée par le backend et stockée dans `AuthSessionProvider` est bien **`3600` secondes (1 heure)** (vérifié dans `widget_test.dart` L.51 : `expect(auth.timeRemaining.inSeconds, greaterThan(3500))`).
2. **« Pourquoi annuler le `Timer` dans `dispose()` de `TokenCountdown` ? »**  
   *Réponse :* Montrer `token_countdown.dart` L.29-32 (`_timer?.cancel()`) : pour éviter toute fuite mémoire (*memory leak*) ou appel `setState()` après la fermeture du widget.
3. **« Que se passe-t-il si le téléphone modifie son horloge locale pour contourner `isExpired` ? »**  
   *Réponse :* Même si le client est trompé, le backend (`@require_auth`, `main_server.py` L.215) re-vérifie `exp` par rapport à l'horloge UTC du serveur et rejette avec `401 Unauthorized`.
