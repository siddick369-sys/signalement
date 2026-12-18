# 05 — ARCHITECTURE CIBLE 100 % LOCALE (OFFLINE-FIRST)

```text
Flutter UI (Liste B3, Carte B7, Formulaire B1, Login/Register B4, File B8)
    │
    ▼
Providers / State Management (réutilisables : AuthSessionProvider, SignalementsProvider)
    │
    ▼
Services métier locaux (contrats compatibles avec les DTO actuels)
    ├── LocalAuthService       (inscription, login PBKDF2/SHA-256 salé, session, logout)
    ├── LocalSignalementService(CRUD, pagination locale 10/page, filtre, suppression créateur)
    ├── LocalMediaService      (copie durable dans ApplicationDocumentsDirectory)
    ├── LocalReactionService   (unicité A2 par user_id + transaction compteurs)
    ├── EmergencyService       (validation & mise à jour A4)
    └── RoutingService         (calcul SERVICE_MAP local A5)
    │
    ▼
Repositories locaux (transactions SQLite atomiques)
    │
    ▼
SQLite local (signalements, local_users, local_reactions, local_revoked_tokens)
+ Stockage fichiers local (photos durables) + FlutterSecureStorage (jeton session)
```

- **Réutilisation de l'existant :** `Signalement`, `SignalementsProvider`, `AuthSessionProvider`, `SecureSessionStorage`, `B2SqliteDb`, `B1CreateForm`, `B3B6PaginatedList`, `OsmMapPage`, `A2ReactionBar`, `A4UrgenceBadge`, `A5ServiceBadge` sont tous réutilisables sans réécrire l'interface utilisateur.
- **Principe d'adaptateur :** Conserver une interface `DataSource` (distante vs locale) permettrait même de garder le backend Flask intact dans le dépôt pour la démonstration en classe tout en livrant un APK autonome si décidé.
