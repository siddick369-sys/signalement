# Application de Signalement Urbain
## Groupe RSI 2 — Séance 4 : Authentification et Jetons (B4)

---

## 🚀 Lancement rapide

### Backend Python
```bash
cd backend_api
pip install flask flask-cors pyjwt
python main_server.py
# Serveur sur http://localhost:5000
# Compte démo : demo / password123
```

### Application Flutter
```bash
cd mobile_app_flutter
flutter pub get
flutter run
# Sur émulateur Android → le serveur est accessible sur 10.0.2.2:5000
```

---

## 🏗️ Architecture du projet

```
projet_signalement_urbain/
├── backend_api/
│   ├── main_server.py                    # API Flask complète (B1-B8 + A2,A4,A5)
│   └── microservices_rsi2/               # 12 microservices démo B4
│       ├── 01_Maryam/                    # Contrôle accès visiteur
│       ├── 02_Siddick/                   # Réception formulaire connexion
│       ├── 03_Edena/                     # Validation locale
│       ├── 04_Ayouba/                    # Vérification backend
│       ├── 05_Faiza/                     # Génération JWT
│       ├── 06_Julien/                    # TTL / Expiration
│       ├── 07_Nguetche/                  # Session RAM
│       ├── 08_Kratos/                    # Intercepteur Authorization
│       ├── 09_Moubeke/                   # Requête protégée
│       ├── 10_Sakinatou/                 # Middleware 201/401
│       ├── 11_Ita/                       # Déconnexion/Révocation
│       └── 12_Tres_Simple/               # Blocage + FICHE_RSI2.md
│
└── mobile_app_flutter/
    └── lib/
        ├── main.dart                     # Point d'entrée
        ├── models/signalement.dart        # Modèle B5 + A2,A4,A5
        ├── core_20_sur_20/               # Implémentation B1-B8 + A2,A4,A5
        ├── microservices_rsi2_client/    # 12 modules Flutter B4
        └── demo_panel/demo_rsi2_panel.dart  # Panneau démo 12 boutons
```

---

## 🎓 Fonctionnalités implémentées

### Base (14 pts)
| Code | Fonctionnalité | Statut |
|------|---------------|--------|
| B1 | Création signalement (type, titre, description, photo, GPS) | ✅ |
| B2 | Base SQLite (table + CRUD + index) | ✅ |
| B3 | Liste paginée (10/page) | ✅ |
| B4 | Authentification + Jetons JWT | ✅ **RSI 2** |
| B5 | HTTPS + JSON + gestion erreurs 40x/50x | ✅ |
| B6 | Images asynchrones + cache | ✅ |
| B7 | Carte OpenStreetMap + attribution + Ma Position | ✅ |
| B8 | File d'attente hors-ligne + synchro réseau | ✅ |

### Avancées (6 pts)
| Code | Fonctionnalité | Statut |
|------|---------------|--------|
| A2 | Réactions (👍 👎 ❗) | ✅ |
| A4 | Niveau d'urgence (badge coloré) | ✅ |
| A5 | Routage service compétent | ✅ |

---

## 🎤 Déroulement de la démo (25 min)

| Phase | Durée | Contenu |
|-------|-------|---------|
| Exposé | 10 min | 12 membres × 50 secondes chacun |
| Démo | 10 min | Onglet "Démo RSI 2" → 12 boutons → chaque membre clique le sien |
| Questions | 5 min | Jury |

### Ordre de démo
1. **Maryam** → Visiteur consulte, clic "Créer" → redirection Login
2. **Siddick** → Ouvre écran de connexion
3. **Edena** → Champ vide → erreur locale immédiate
4. **Ayouba** → Mauvais MDP → 401 ; bon MDP → 200
5. **Faiza** → Structure JWT (header.payload.signature)
6. **Julien** → Compte à rebours du token
7. **Nguetche** → Etat session en RAM
8. **Kratos** → En-tête Authorization prévisualisé
9. **Moubeke** → Envoi signalement → 201 Created
10. **Sakinatou** → Réponse middleware 201 vs 401
11. **Ita** → Clic "Se déconnecter" → JTI révoqué
12. **Tres_Simple** → Test avec token révoqué → 401 + Schéma

---

*Projet académique — Application de Signalement Urbain — RSI 2*
