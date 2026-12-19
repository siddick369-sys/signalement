# P2 — Matrice des Permissions

| Action / Endpoint | Visiteur | Citoyen | Modérateur | Administrateur |
|---|---:|---:|---:|---:|
| Consulter signalements publics (`GET /api/signalements`) | OUI | OUI | OUI | OUI |
| Consulter historique public (`GET /api/signalements/<id>/history`) | OUI | OUI | OUI | OUI |
| Créer un signalement (`POST /api/signalements`) | NON (`401`) | OUI | OUI | OUI |
| Supprimer son propre signalement (`DELETE /api/signalements/<id>`) | NON (`401`) | OUI | OUI | OUI |
| Changer un statut (`PATCH /api/signalements/<id>/status`) | NON (`401`) | NON (`403`) | OUI | OUI |
| Liste de modération filtrée (`GET /api/admin/signalements`) | NON (`401`) | NON (`403`) | OUI | OUI |
| Statistiques réelles (`GET /api/admin/stats`) | NON (`401`) | NON (`403`) | OUI | OUI |
| Lister les comptes (`GET /api/admin/users`) | NON (`401`) | NON (`403`) | NON (`403`) | OUI |
| Changer un rôle (`PATCH /api/admin/users/<id>/role`) | NON (`401`) | NON (`403`) | NON (`403`) | OUI (hors soi-même & dernier admin) |
| Consulter le journal d'audit (`GET /api/admin/audit-logs`) | NON (`401`) | NON (`403`) | NON (`403`) | OUI |
| Modifier / supprimer `audit_logs` | NON (`405`) | NON (`405`) | NON (`405`) | NON (`405`) |
