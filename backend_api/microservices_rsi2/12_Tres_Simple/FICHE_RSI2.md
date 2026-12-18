# Fiche Livrable — Fonctionnalité B4 : Authentification et Jetons
**Groupe RSI 2 — Séance 4 | Angle : Connexion**
**Membres : Maryam, Siddick, Edena, Ayouba, Faiza, Julien, Nguetche, Kratos, Moubeke, Sakinatou, Ita, Tres_Simple**

---

## 1. Notions clés

| Notion | Définition |
|--------|-----------|
| **JWT** | JSON Web Token — jeton signé en 3 parties : Header.Payload.Signature |
| **HS256** | Algorithme de signature HMAC-SHA256 utilisé pour signer le JWT |
| **Access Token** | Jeton d'accès à durée limitée (1h) accordé après authentification réussie |
| **Bearer Token** | Schéma HTTP : `Authorization: Bearer <token>` |
| **TTL** | Time To Live — durée de validité du token (champ `exp` dans le payload) |
| **JTI** | JWT ID — identifiant unique du token, utilisé pour la révocation |
| **Révocation** | Invalidation immédiate d'un token avant son expiration (liste noire) |
| **Mode visiteur** | Accès en lecture seule sans compte, création bloquée |
| **Middleware** | Couche intermédiaire qui vérifie le token avant chaque route protégée |
| **SHA-256** | Fonction de hachage utilisée pour ne jamais stocker les mots de passe en clair |

---

## 2. Schéma du parcours de connexion B4

```mermaid
flowchart TD
    A["👤 Visiteur"] -->|"Consulte la liste/carte"| B["✅ Accès autorisé\n(Maryam)"]
    A -->|"Clique Créer un signalement"| C["🔒 Redirection Login\n(Maryam)"]
    C --> D["📱 Écran de Connexion\nIdentifiant + MDP\n(Siddick)"]
    D -->|"Saisie"| E["🔍 Validation locale\nFormat + Longueur\n(Edena)"]
    E -->|"Format invalide"| D
    E -->|"Format OK"| F["🌐 POST /auth/login\nSHA-256 du MDP\n(Ayouba)"]
    F -->|"Mauvais identifiants"| G["❌ 401 Unauthorized\n→ Message erreur"]
    G --> D
    F -->|"Identifiants valides"| H["🔑 Génération JWT\nHS256 + JTI + exp\n(Faiza)"]
    H --> I["⏱️ TTL = 3600s\nCompte à rebours\n(Julien)"]
    I --> J["💾 Session RAM\nProvider Flutter\n(Nguetche)"]
    J --> K["🔐 Intercepteur HTTP\nAuthorization: Bearer\n(Kratos)"]
    K --> L["📤 POST /api/signalements\nRequête protégée\n(Moubeke)"]
    L --> M["🛡️ Middleware Backend\n4 vérifications\n(Sakinatou)"]
    M -->|"Token valide"| N["✅ 201 Created\nSignalement enregistré"]
    M -->|"Token invalide/absent"| O["❌ 401 Unauthorized\nAccès refusé"]
    J --> P["🚪 Déconnexion\nPOST /auth/logout\n(Ita)"]
    P --> Q["🗑️ JTI révoqué\n+ Session RAM effacée"]
    Q --> R["🧪 Test post-déco\nToken révoqué → 401\n(Tres_Simple)"]
    R --> S["✅ Blocage confirmé\nSécurité validée"]
```

---

## 3. Répartition des 12 membres

| # | Membre | Microservice | Tâche |
|---|--------|-------------|-------|
| 1 | **Maryam** | Contrôle accès visiteur | Autorise lecture, bloque création sans compte |
| 2 | **Siddick** | UI Login | Écran connexion : champs, masquage MDP, spinner |
| 3 | **Edena** | Validateur client | Contrôle format identifiant/MDP avant envoi réseau |
| 4 | **Ayouba** | Vérificateur backend | POST /auth/verify — SHA-256 — 401 si invalide |
| 5 | **Faiza** | Émetteur token | Génération JWT HS256 (header.payload.signature) |
| 6 | **Julien** | TTL / Expiration | Champ `exp`, compte à rebours, 401 si expiré |
| 7 | **Nguetche** | Session RAM | Réception JSON, Provider Flutter, état connecté |
| 8 | **Kratos** | Intercepteur HTTP | Injection auto `Authorization: Bearer <token>` |
| 9 | **Moubeke** | Requête protégée | POST /api/signalements avec token (B1) |
| 10 | **Sakinatou** | Middleware backend | 4 vérifications → 201 OK ou 401 KO |
| 11 | **Ita** | Déconnexion | POST /auth/logout — révocation JTI — effacement RAM |
| 12 | **Tres_Simple** | Blocage post-déco | Preuve 401 après déco + fiche + schéma |

---

## 4. Difficultés rencontrées

| Difficulté | Solution adoptée |
|-----------|-----------------|
| Token expiré pendant la démo | Durée TTL = 1h, suffisant pour une démo de 10 min |
| Révocation sans base de données partagée | Table `revoked_tokens` SQLite vérifiée à chaque requête |
| Stockage RAM vs persistant | RAM (Provider) = session courante ; stockage sécurisé = RSI 3 |
| Import HTTP Android (émulateur) | `10.0.2.2:5000` au lieu de `localhost` pour l'émulateur |
| Masquage du mot de passe | `obscureText: true` + `IconButton` toggle dans Flutter |

---

## 5. Code clé à montrer lors de la démo

### Génération du JWT (Faiza — Python)
```python
payload = {
    "sub": user_id, "username": username, "jti": str(uuid.uuid4()),
    "iat": datetime.utcnow(),
    "exp": datetime.utcnow() + timedelta(hours=1)
}
token = jwt.encode(payload, SECRET_KEY, algorithm="HS256")
```

### Intercepteur Bearer (Kratos — Dart)
```dart
headers['Authorization'] = 'Bearer $token';
```

### Middleware (Sakinatou — Python)
```python
@app.route("/api/signalements", methods=["POST"])
@require_auth
def create_signalement():
    ...  # Exécuté seulement si le token est valide
```

---

*Livrable B4 — Fonctionnalité Authentification et Jetons — RSI 2 — Séance 4*
