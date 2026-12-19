# P2 — Audit Initial : Administration & Modération

**Date :** 19 décembre 2026  
**Prérequis :** P1.2 certifié sur `signalement-urbain-staging` (`msulkyzljmoieoyrxvyq`).

## 1. Déjà disponible (réutilisé)
- Colonne `users.role` (`citizen`, `moderator`, `admin`) avec défaut `'citizen'` et contrainte `CHECK`.
- `PATCH /api/signalements/<sid>/status` (contrôle de rôle en base, machine à états P1, transaction atomique + concurrence optimiste).
- `GET /api/signalements/<sid>/history` (chronologique, paginé, sans ID privé).
- Design System P0 (`AppTheme`, `AppColors`, `AppSurfaceCard`, `StatusPill`, `EmptyStateView`, `SectionHeader`).
- `SignalementTimeline` et `SignalementLifecycle` (P1).

## 2. Absent (à implémenter en P2)
- Table `audit_logs` (journal d'audit immuable des actions sensibles).
- `GET /auth/me` retournant le rôle réel depuis la base.
- `GET /api/admin/signalements` (liste paginée avec filtres combinables `status`, `type`, `urgence`, recherche `q`).
- `GET /api/admin/stats` (agrégats SQL réels, zéro donnée fictive).
- `GET /api/admin/users` (liste paginée sans `password_hash`).
- `PATCH /api/admin/users/<uid>/role` (gestion sécurisée des rôles, anti-auto-élévation/démotion, protection du dernier admin).
- `GET /api/admin/audit-logs` (lecture seule paginée, admin uniquement).
- Écrans Flutter P2 (`ModerationDashboardScreen`, `ModerationDetailScreen`, `AdminUsersScreen`) + `AdminService`.
