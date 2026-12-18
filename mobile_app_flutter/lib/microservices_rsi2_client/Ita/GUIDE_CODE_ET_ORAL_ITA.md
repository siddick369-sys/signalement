# Guide Code & Oral Complet — Ita (Étape 11 RSI 2 + Hors-Ligne & Synchro B8)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 11) :** **Déconnexion et Révocation serveur** du jeton JWT (`POST /auth/logout` + table noire SQLite `revoked_tokens`).
* **Module Socle Commun :** **Fonctionnement Hors-Ligne et Synchronisation automatique/manuelle (B8)** (`B8OfflineQueue`, `B8OfflineQueuePage`).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Ita**.  
> Je gère deux mécanismes essentiels : la **révocation de déconnexion** et la **synchronisation hors-ligne B8**.  
>  
> 1. Lors de la déconnexion (`POST /auth/logout`), vider la RAM ne suffit pas si quelqu'un a intercepté le JWT. Mon service extrait le `jti` et l'enregistre dans la table SQLite **`revoked_tokens`** (`main_server.py` et `11_Ita/logout_service.py`), tandis que `LogoutButtonWidget` vide `AuthSessionProvider`.  
> 2. En mode hors-ligne (`b8_offline_queue.dart`), si `B1CreateForm` échoue faute de réseau, `enqueue()` sauvegarde le signalement et ses photos en SQLite avec `is_synced = 0`. Dès que `isBackendReachable()` (`GET /`) répond, `syncPending()` — protégé par un verrou `_isSyncing` — téléverse les photos puis envoie le signalement avec son `id` d'idempotence, marque `is_synced = 1` après confirmation `201/200`, ou conserve l'erreur dans `last_error`. Tout est visible dans `/offline-queue` (`b8_offline_queue_page.dart`). »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Logout & Blacklist SQLite Backend | `backend_api/main_server.py` | `logout()` (L.340-352), table `revoked_tokens` (L.105-110) |
| Microservice Logout dédié | `backend_api/microservices_rsi2/11_Ita/logout_service.py` | `logout()` (L.12-57), `list_revoked()` (L.59-70) |
| Bouton Logout Flutter | `mobile_app_flutter/lib/microservices_rsi2_client/Ita/logout_button.dart` | `LogoutButtonWidget` (L.10-86), `_logout()` (L.22-52) |
| Moteur File Hors-Ligne (B8) | `mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue.dart` | `isBackendReachable()` (L.19-28), `enqueue()` (L.31-43), `syncPending()` (L.46-152), `startAutoSync()` (L.155-166) |
| Écran File d'Attente Hors-Ligne | `mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue_page.dart` | `B8OfflineQueuePage` (L.14-184), `_syncNow()` (L.39-57) |
| Accès depuis Menu Drawer & Auto-sync | `mobile_app_flutter/lib/widgets/app_drawer.dart` & `lib/main.dart` | Route `/offline-queue` (`app_drawer.dart` L.136-143, `main.dart` L.49 & 77-86) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Que se passe-t-il si le Wi-Fi est allumé mais sans accès au serveur ? »**  
   *Réponse :* Montrer `isBackendReachable()` dans `b8_offline_queue.dart` L.19-28 : on teste réellement `GET /` avec timeout 3s avant d'entamer la boucle d'envoi.
2. **« Comment évitez-vous les doubles envois si le timer de 30s et le bouton manuel se lancent ensemble ? »**  
   *Réponse :* Montrer le verrou `static bool _isSyncing` (`b8_offline_queue.dart` L.50-52 et `finally { _isSyncing = false; }` L.143) ET l'idempotence serveur sur le champ `'id'` (`main_server.py` L.526-539).
3. **« Que fait l'app si un signalement hors-ligne échoue lors de la synchro (ex: token expiré 401) ? »**  
   *Réponse :* Montrer `b8_offline_queue.dart` L.128-136 : il n'est **pas** marqué `is_synced = 1` ; l'erreur est enregistrée via `B2SqliteDb.markFailed(sid, errMsg)` et affichée à l'utilisateur dans `B8OfflineQueuePage` avec un bouton **Réessayer**.
4. **« Pourquoi utiliser une table `revoked_tokens` avec seulement le `jti` ? »**  
   *Réponse :* Un `jti` est un UUID court (36 octets) indexé par clé primaire (`TEXT PRIMARY KEY`) : la vérification reste quasi instantanée.
