# P4.1 — Baseline & Intégrité du Projet

**Date :** 19 décembre 2026  
**Dépôt :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`  
**Branche :** `main`  
**HEAD :** `42cad83da143ce64e4f8d4ff871ef4bac35eca78`  
**`git diff --check` :** exit `0` (aucune erreur de syntaxe/espace blanc).

---

## 1. Empreintes SHA-256 des fichiers critiques avant audit P4

| SHA-256 | Fichier |
|---|---|
| `02D6120AFA1D66C4E9332562598E26ACEFEEC272EF4FDDD88718F7DB2B584942` | `backend_api/main_server.py` |
| `7E135B109AD55C05277DA281A3657ACF6A9740566C44E4D3F8F26F2FD3E7DADF` | `backend_api/db.py` |
| `28DB63FE01DB069A4CFCEC5299F781CF564D5289F1DF7F2026848A8F36CEF534` | `backend_api/lifecycle.py` |
| `E1723622405F41C25DDE260EB5CB3046B79B212466C991EF2C8392BDA37444EA` | `backend_api/config.py` |
| `8E3011F82E0A92D2A2B378525A66D9DE510C36EFF2E721ED0CD64B1A9137C341` | `backend_api/storage_service.py` |
| `1E6624676039494F6EDFFDE44124FC3D1CA3C80BDB2116D657DF355E1DDB0A56` | `backend_api/Dockerfile` |
| `847715DD7CB891CDD6D69E57F2CB33248AEFC7C7D9563E61C08305B4A3DA69D3` | `backend_api/requirements.txt` |
| `A9F329733125A45C563D49F1B70B700E2FC17FB004996EBAD3D8533B1751C9AF` | `backend_api/migrations/001_init_supabase.sql` |
| `12C6CF4ED3BC33D0B58B741467BD5A6975DEB5504DD58AFAC7C241B53C7F186D` | `backend_api/migrations/003_p1_lifecycle.sql` |
| `C929348C1734D830F8EDADF11B17C6DAE06B2CA35B8F938ED4401F72DFB89052` | `backend_api/migrations/004_p2_admin_audit.sql` |
| `8D902809FEC77F511F371B3D246564AB4ED211C2F81C249B9DBB5AD2128BD9F2` | `backend_api/migrations/005_p3_evolution.sql` |
| `64310E9EB80DCEA5280F587F6535A1A7911211A8B8EC15D26FA59C701AA5FD1D` | `mobile_app_flutter/lib/main.dart` |
| `89C9F38DA4D9A5565FE4F224FAFA830442F51C251352AF115F514FFF0E86D641` | `mobile_app_flutter/lib/models/signalement.dart` |
| `DE7F4F4FB5D62E70468F442B27AD9BD0DCF43528909952467BB1115DC4A98088` | `mobile_app_flutter/lib/providers/signalements_provider.dart` |
| `81F669D878DEC39CC45991E7EA53F7CB5C740E2E288AD6817E67C40A1457BC53` | `mobile_app_flutter/lib/services/admin_service.dart` |
| `9C50184AD9202629CD09B1D6750EF02EF868C00FCAAC21ABFCA2C6D83CE0B13A` | `mobile_app_flutter/lib/screens/notifications_screen.dart` |
| `2EE11E6DC03E5D69638F998E636986BAA7D829B877D0A3FEAA543357173B0D34` | `mobile_app_flutter/lib/screens/signalement_detail_screen.dart` |
| `A8E86B40CED1ED0A4DEB9094D4924EE971DC9053E70918CE673BEB1F7EEA773C` | `mobile_app_flutter/lib/screens/admin/moderation_dashboard_screen.dart` |
| `75F6B035DC1B07BD802FCE63824BDFCBD2086121EB34B776F2D543A1F11B245F` | `mobile_app_flutter/lib/screens/admin/moderation_detail_screen.dart` |
| `1D4B9AEE7C70AA9649B7D12C8CC3D59573F66F0B59C77617E67C40A1457BC53` | `mobile_app_flutter/lib/screens/admin/admin_users_screen.dart` |

## 2. Environnements identifiés & limites de l'audit

- **Staging Supabase :** `signalement-urbain-staging` (`ref: msulkyzljmoieoyrxvyq`, PostgreSQL **17.12.0.010**, `eu-west-3`).
- **Production Supabase (STRICTEMENT NON TOUCHÉE) :** `signalement-urbain-prod` (`ref: chbvbarvwxnlmwymavft`, PostgreSQL **17.12.0.010**, `eu-west-3`).
- **Limites :** aucune exécution sur Render HTTP live ni sur smartphone Android physique dans cette mission d'audit.
