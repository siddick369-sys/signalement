# P1.2 — Baseline & Audit Initial

**Date :** 19 décembre 2026  
**Dépôt :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`  
**Branche :** `main`  
**HEAD :** `42cad83da143ce64e4f8d4ff871ef4bac35eca78`

---

## 1. État Git avant intervention

Fichiers suivis modifiés (non commités, issus de P0 / P1) :
- `backend_api/db.py`
- `backend_api/main_server.py`
- `mobile_app_flutter/lib/core_20_sur_20/advanced_a2_a4_a5.dart`
- `mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart`
- `mobile_app_flutter/lib/core_20_sur_20/b2_sqlite_db.dart`
- `mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart`
- `mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue.dart`
- `mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue_page.dart`
- `mobile_app_flutter/lib/main.dart`
- `mobile_app_flutter/lib/microservices_rsi2_client/Siddick/login_screen.dart`
- `mobile_app_flutter/lib/microservices_rsi2_client/Siddick/register_screen.dart`
- `mobile_app_flutter/lib/models/signalement.dart`
- `mobile_app_flutter/lib/providers/signalements_provider.dart`
- `mobile_app_flutter/lib/widgets/app_drawer.dart`
- `mobile_app_flutter/lib/widgets/connectivity_info_dialog.dart`

Fichiers non suivis majeurs : `backend_api/lifecycle.py`, `backend_api/migrations/003_p1_lifecycle.sql`, `backend_api/tests/`, `mobile_app_flutter/lib/models/signalement_lifecycle.dart`, `mobile_app_flutter/lib/screens/`, `mobile_app_flutter/lib/theme/`, `mobile_app_flutter/lib/widgets/signalement_timeline.dart`, `mobile_app_flutter/lib/widgets/ui_components.dart`, `mobile_app_flutter/test/p1_lifecycle_test.dart`, rapports `UI_UX_*`, `P1_*`, `P1_1_*`.

## 2. Empreintes SHA-256 des fichiers critiques

| SHA-256 | Fichier |
|---|---|
| `5C94C10BC5C1D9DE36197FCB493A13F2A3480E6AE299586F2FB0FDE64C11A55A` | `backend_api/main_server.py` |
| `7E135B109AD55C05277DA281A3657ACF6A9740566C44E4D3F8F26F2FD3E7DADF` | `backend_api/db.py` |
| `28DB63FE01DB069A4CFCEC5299F781CF564D5289F1DF7F2026848A8F36CEF534` | `backend_api/lifecycle.py` |
| `E1723622405F41C25DDE260EB5CB3046B79B212466C991EF2C8392BDA37444EA` | `backend_api/config.py` |
| `8E3011F82E0A92D2A2B378525A66D9DE510C36EFF2E721ED0CD64B1A9137C341` | `backend_api/storage_service.py` |
| `A9F329733125A45C563D49F1B70B700E2FC17FB004996EBAD3D8533B1751C9AF` | `backend_api/migrations/001_init_supabase.sql` |
| `12C6CF4ED3BC33D0B58B741467BD5A6975DEB5504DD58AFAC7C241B53C7F186D` | `backend_api/migrations/003_p1_lifecycle.sql` |
| `BFCCA3CCF5F9E064BBC445AFF794DC579C7C8262D17103707A0B954D1C37394D` | `backend_api/tests/test_p1_lifecycle.py` |
| `A504A6D4D52E342D9DAF2CA620F80AB842EC41298505F855B658BC41692A23B8` | `backend_api/tests/test_p1_postgres16.py` |
| `D959F1337C310E1E691EA435623DEC3B96BE8736A0260DF3115936C754AE49B0` | `mobile_app_flutter/lib/models/signalement.dart` |
| `4E59C7ED57A7E4037F7ED10ED095A9BF075B35DB6A90B5272A336D21F56CBBD3` | `mobile_app_flutter/lib/models/signalement_lifecycle.dart` |
| `A378E90086DF541E43B22EB05AF6D7E6B31C291280A5515459B76858A77A6110` | `mobile_app_flutter/lib/widgets/signalement_timeline.dart` |
| `3C08B332A8629C681F9B66573273343D8FF2D8B63DDBCB2E1CD56DD4A274F990` | `mobile_app_flutter/lib/screens/signalement_detail_screen.dart` |
| `9789075EEC7D76E11514813A12EBACCAA9FE8FE6AE0207A2790E4158C3707347` | `mobile_app_flutter/lib/providers/signalements_provider.dart` |
| `74DCB1E6D9FADCED24272B909EC3D74435F7AF5A451C61928BBE5ED100BCB90A` | `mobile_app_flutter/lib/core_20_sur_20/b2_sqlite_db.dart` |
| `3F1E3BF1B577AF6B571AE99E0EB46914C6A440B4BF8D153AB4DB7C8BF0B4C477` | `mobile_app_flutter/lib/core_20_sur_20/b3_b6_paginated_list.dart` |
| `5C9F0F211A2A9B684D6DC22E35DFE1DAEE26C9C355D251BD6B6DF63358E40DBF` | `mobile_app_flutter/lib/core_20_sur_20/b8_offline_queue.dart` |

## 3. Découverte critique sur l'environnement Supabase (lecture seule via MCP)

Appel MCP `supabase_mcp:list_projects` :
- **Projet unique accessible :** `signalement-urbain-prod` (`ref: chbvbarvwxnlmwymavft`, région `eu-west-3`, statut `ACTIVE_HEALTHY`, moteur **PostgreSQL 17.12.0.010**).
- **Aucun projet Supabase de staging distinct n'existe.**
- Conformément aux règles de sécurité, `signalement-urbain-prod` n'a **pas** été utilisé comme environnement de test et **aucune migration distante** n'a été exécutée.

## 4. Risques & écarts identifiés

1. **Absence d'environnement staging distant distinct** → bloquant pour la certification complète de staging Supabase/Storage/Render.
2. **Version PostgreSQL en production (`17.12.0.010`)** différente de la version locale testée (`postgres:16-alpine`).
3. **Absence de test sur appareil Android physique** (mode clair/sombre, `sqflite` natif, reprise réseau B8).
