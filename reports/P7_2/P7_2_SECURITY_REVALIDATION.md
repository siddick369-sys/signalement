# P7_2_SECURITY_REVALIDATION — Revalidation sécurité et protection IDOR (LOT 2)

**Statut :** **`VALIDATED`**

## 1. Durcissement de `check_user_active_status()` ([p7_features.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/p7_features.py))
- **Correction appliquée :** l'ancien `except Exception: return True, "ok"` (fail-open) a été remplacé par une vérification stricte :
  - Tolère uniquement l'absence des colonnes P7 avant application de `006` (`pgcode == "42703"` ou `"no such column"` ou `"column ... does not exist"`).
  - Toute erreur de connexion DB ou erreur SQL inattendue **échoue fermé (`return False, ...` → HTTP `403`)**.

## 2. Preuves automatisées (`test_p7_features.py`)
Commande : `python -m unittest discover -s tests -p "test_*.py" -v` → **`36` tests exécutés, `31` OK (`5` PG16 skipped), code de sortie `0`** :
- **`test_08_check_user_active_status_fails_closed_on_db_error` :** simule une coupure DB (`RuntimeError("DB connection lost")`) → `GET /api/users/me/profile` renvoie **`403`**.
- **`test_09_idor_cross_user_isolation` :** prouve l'isolation inter-utilisateurs :
  - Un tiers (`user C`) ne voit pas la conversation `A <-> B`, reçoit **`403`** sur `/respond`, `/messages` (`GET`/`POST`), `/close`.
  - `user C` ne peut pas supprimer le jeton FCM de `user A`.
  - `user C` reçoit **`403`** sur `/api/admin/user-reports` et `/api/admin/users/<uid>/sanctions`.
- **`test_05` :** une suspension ou un bannissement bloque immédiatement le JWT existant avec **`403`**.
