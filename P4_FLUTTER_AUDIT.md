# P4.4 — Audit Flutter & Expérience Utilisateur

**Date :** 19 décembre 2026  

---

## 1. Analyse statique & Tests automatisés (reproduits en P4)
- **`dart analyze lib/ test/` :** **0 erreur, 0 warning**, 15 `info` préexistants (tous situés dans d'anciens fichiers : `demo_rsi2_panel.dart`, `token_inspector.dart`, `token_countdown.dart`, `response_handler.dart`, `photo_picker_web.dart`). **0 issue** dans tous les fichiers P0, P1, P2 et P3.
- **`flutter test --no-pub` :** **`40/40 PASS`** (`00:14 +40`, 0 échec, 0 test ignoré).

## 2. Audit des parcours & UI/UX
- **Authentification & Navigation :** `AuthSessionProvider` gère visiteur, citoyen, modérateur et administrateur (`role` rafraîchi via `/auth/me` au démarrage et après login). Les entrées `Espace modération` et `Utilisateurs & rôles` sont conditionnées au rôle mais restent protégées côté backend.
- **Parcours citoyen (B1–B8, A2/A4/A5, P0/P1/P3.1–P3.3) :** création, GPS, multi-photos, pagination, filtres/tri serveur (`sort`, `type`, `mine`), timeline P1, notifications à la demande (`NotificationsScreen`, zéro polling), preuve photo de résolution.
- **Parcours modérateur & admin (P2, P3.4) :** dashboard statistiques réelles, recherche, filtres statut/urgence, transitions validées, motif de rejet, photo de résolution, gestion des rôles (`AdminUsersScreen`), export CSV presse-papiers.
- **Anomalies / manques relevés (non bloquants) :**
  - **P2-F1 (gravité P2) :** `ModerationDashboardScreen` charge uniquement la page 1 (`per_page=20`) sans bouton *Charger plus* dans l'UI.
  - **P3-F2 (gravité P3) :** pas d'écran dédié pour `GET /api/admin/audit-logs` dans Flutter (disponible côté API).
  - **Limite physique :** aucun test visuel exécuté sur smartphone Android physique (Redmi 13C) pour P1/P2/P3.
