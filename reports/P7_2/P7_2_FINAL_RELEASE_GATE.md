# P7_2_FINAL_RELEASE_GATE — Final Release Gate avant Production

**Projet :** Signalement Urbain  
**Branche :** `main` | **HEAD :** `123e0e63b1db363733ca4e0e33b5b41078fdea92`  
**Décision CTO globale :** **`VALIDATED WITH LIMITATIONS`** *(autorisable pour mise en production sous réserve des conditions ci-dessous)*

## 1. Tableau de statut par lot
| Lot | Périmètre | Statut |
|---|---|---|
| LOT 1 | Revalidation SQL `006_p7_features.sql` + RLS réelle (`app_anon`) sur PG isolé | **`VALIDATED`** |
| LOT 2 | Durcissement fail-closed `check_user_active_status()` + tests IDOR (`31/31` backend PASS) | **`VALIDATED`** |
| LOT 3 | Validation PostgreSQL 17.12 locale | **`VALIDATED WITH LIMITATIONS`** *(validé sur PG 16.15 ; pull PG 17 bloqué)* |
| LOT 4 | Inspection lecture seule Supabase Production (`003`, `004`, `005` confirmées) | **`VALIDATED`** |
| LOT 5 | Préparation Render Free & FCM HTTP v1 | **`VALIDATED WITH LIMITATIONS`** *(OAuth2 FCM auto-renouvelé + SDK Android à câbler)* |

## 2. État Git & empreintes SHA-256 des fichiers critiques
- **Modifications locales conservées** (`git status --short` : 16 fichiers suivis modifiés, nouveaux modules P7 + `reports/` non suivis ; aucun commit/push).
- **Empreintes SHA-256 :**
  - `60C12D3CF44ED312AB11D5F1FB327A75F3354943DF82C8693BD148B85902F3D2`  `backend_api/main_server.py`
  - `E854C8D2A225D4A1D8F449C3CD31E0ADBAFF304D15D94CC65731A91F7C74DB25`  `backend_api/p7_features.py`
  - `6051E0426040C41A1675AD2327A72934CDE11BE7116D37A12A457CEE1E06FABB`  `backend_api/security_utils.py`
  - `7E135B109AD55C05277DA281A3657ACF6A9740566C44E4D3F8F26F2FD3E7DADF`  `backend_api/db.py`
  - `E1723622405F41C25DDE260EB5CB3046B79B212466C991EF2C8392BDA37444EA`  `backend_api/config.py`
  - `6621E11209032EC1750A05399573FBA6B6FF6F32BABAA8C4382B38B71F9436AA`  `backend_api/migrations/006_p7_features.sql`
  - `3173238E157D3587F0076F141642F9ECB2B51B057746D0C9EF06D712AC34E6E7`  `mobile_app_flutter/lib/main.dart`
  - `CC130EFAC7C4A8D51B24E472E9FFD1E35C3648C19F24465B15422719BFC8AD0A`  `mobile_app_flutter/lib/theme/app_theme.dart`
  - `78488FBE48EB276A84BFAD994D876B092ED74BE9A862759DB5B1D242EA3CDBB2`  `mobile_app_flutter/lib/services/p7_api_service.dart`

## 3. Conditions exactes avant autorisation de mise en production
1. Mettre à jour `DATABASE_URL` sur Render avec l'**URI Transaction Pooler** Supabase (IPv4, port **`6543`**) et vérifier `GET /ready` → `200`.
2. Effectuer une sauvegarde logique préalable (`pg_dump`) si des données existent en Production, puis appliquer `006_p7_features.sql` sur Supabase Production (`chbvbarvwxnlmwymavft`).
3. Autoriser le commit + push sur `main`, puis déclencher le redéploiement manuel Render et exécuter les tests E2E sur le **Redmi 13C**.
4. Accepter explicitement que le Push FCM système (app fermée) reste désactivé/limité tant que `google-auth` + `FCM_SERVICE_ACCOUNT_JSON` et le SDK Firebase Android ne sont pas ajoutés.
