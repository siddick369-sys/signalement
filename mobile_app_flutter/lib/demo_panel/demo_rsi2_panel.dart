// =============================================================
//  PANNEAU DE DÉMONSTRATION RSI 2 — 12 ÉTAPES / 12 MEMBRES
//  Onglet interactif "Démo Séance 4 - RSI 2 (12 Membres)"
//  100% SANS EMOJI — Icônes vectorielles SVG
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import '../microservices_rsi2_client/Siddick/login_screen.dart';
import '../microservices_rsi2_client/Edena/client_validator.dart';
import '../microservices_rsi2_client/Ayouba/auth_http_client.dart';
import '../microservices_rsi2_client/Faiza/token_inspector.dart';
import '../microservices_rsi2_client/Julien/token_countdown.dart';
import '../microservices_rsi2_client/Kratos/auth_interceptor.dart';
import '../microservices_rsi2_client/Moubeke/protected_signalement_sender.dart';
import '../microservices_rsi2_client/Sakinatou/response_handler.dart';
import '../microservices_rsi2_client/Ita/logout_button.dart';
import '../microservices_rsi2_client/Tres_Simple/post_logout_test.dart';
import '../widgets/app_svg_icons.dart';

class DemoRsi2Panel extends StatefulWidget {
  const DemoRsi2Panel({super.key});

  @override
  State<DemoRsi2Panel> createState() => _DemoRsi2PanelState();
}

class _DemoRsi2PanelState extends State<DemoRsi2Panel> {
  int _activeStep = 0; // 0 à 11 pour les 12 membres
  String? _lastRevokedToken;

  static const List<Map<String, dynamic>> _members = [
    {
      'num': 1,
      'name': 'Maryam',
      'folder': '01_Maryam',
      'role': 'Contrôle accès Mode Visiteur',
      'color': Color(0xFF1565C0),
      'desc': 'Lecture libre liste & carte sans compte, création bloquée (403).'
    },
    {
      'num': 2,
      'name': 'Siddick',
      'folder': '02_Siddick',
      'role': 'Interface Écran Connexion (UI Login)',
      'color': Color(0xFF1976D2),
      'desc': 'Champs identifiant/mdp, toggle visibilité et indicateur d\'envoi.'
    },
    {
      'num': 3,
      'name': 'Edena',
      'folder': '03_Edena',
      'role': 'Validation Locale des Identifiants',
      'color': Color(0xFF0288D1),
      'desc': 'Contrôle syntaxe et longueur minimale côté client avant tout appel réseau.'
    },
    {
      'num': 4,
      'name': 'Ayouba',
      'folder': '04_Ayouba',
      'role': 'Microservice Backend Vérification',
      'color': Color(0xFF0097A7),
      'desc': 'Hachage SHA-256 en base et rejet 401 si mauvais mot de passe.'
    },
    {
      'num': 5,
      'name': 'Faiza',
      'folder': '05_Faiza',
      'role': 'Microservice Émission Jeton (JWT)',
      'color': Color(0xFF00796B),
      'desc': 'Génération et signature du token JWT (Header.Payload.Signature).'
    },
    {
      'num': 6,
      'name': 'Julien',
      'folder': '06_Julien',
      'role': 'Gestion Durée de Validité (TTL)',
      'color': Color(0xFF388E3C),
      'desc': 'Calcul du temps restant (exp - now) et compte à rebours dynamique.'
    },
    {
      'num': 7,
      'name': 'Nguetche',
      'folder': '07_Nguetche',
      'role': 'Mise en Session RAM Mobile',
      'color': Color(0xFF558B2F),
      'desc': 'Stockage en mémoire vive (Provider) sans base SQLite ni persistant.'
    },
    {
      'num': 8,
      'name': 'Kratos',
      'folder': '08_Kratos',
      'role': 'Injection En-tête HTTP Authorization',
      'color': Color(0xFFE65100),
      'desc': 'Construction automatique du header Authorization: Bearer <token>.'
    },
    {
      'num': 9,
      'name': 'Moubeke',
      'folder': '09_Moubeke',
      'role': 'Envoi Requête Protégée (B1)',
      'color': Color(0xFFD84315),
      'desc': 'Création d\'un signalement complet transmis avec le jeton Bearer.'
    },
    {
      'num': 10,
      'name': 'Sakinatou',
      'folder': '10_Sakinatou',
      'role': 'Gardien Backend (Auth Middleware)',
      'color': Color(0xFFC2185B),
      'desc': 'Contrôle sécurité : 201 Created si valide vs 401 Unauthorized si absent.'
    },
    {
      'num': 11,
      'name': 'Ita',
      'folder': '11_Ita',
      'role': 'Microservice Déconnexion & Révocation',
      'color': Color(0xFFD32F2F),
      'desc': 'Inscription du JTI dans revoked_tokens et vidage de la session RAM.'
    },
    {
      'num': 12,
      'name': 'Tres_Simple',
      'folder': '12_Tres_Simple',
      'role': 'Blocage Post-Déconnexion & Synthèse',
      'color': Color(0xFF512DA8),
      'desc': 'Preuve formelle 401 après déconnexion + schéma récapitulatif & fiche.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    final current = _members[_activeStep];
    final auth = context.watch<AuthSessionProvider>();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          // En-tête officiel de la soutenance
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFF0D47A1),
            child: Row(
              children: [
                AppSvgIcons.user(color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Démo Séance 4 — RSI 2 (12 Membres)',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Fonctionnalité B4 : Authentification et Jetons (Angle Connexion) • 25 min chrono',
                        style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: auth.isAuthenticated ? Colors.green[700] : Colors.orange[800],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    auth.isAuthenticated ? 'CONNECTÉ : ${auth.username}' : 'MODE VISITEUR',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Barre horizontale défilante des 12 boutons des membres
          Container(
            height: 64,
            color: Colors.white,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              itemCount: _members.length,
              itemBuilder: (context, idx) {
                final m = _members[idx];
                final isSelected = _activeStep == idx;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: isSelected ? Colors.white : m['color'] as Color,
                      child: Text(
                        '${m['num']}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? m['color'] as Color : Colors.white,
                        ),
                      ),
                    ),
                    label: Text(
                      m['name'] as String,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: m['color'] as Color,
                    backgroundColor: Colors.grey[100],
                    onSelected: (selected) {
                      if (selected) setState(() => _activeStep = idx);
                    },
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Zone de contenu interactif dédiée au membre sélectionné
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Carte descriptive du rôle du membre
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: current['color'] as Color, width: 2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: (current['color'] as Color).withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${current['num']}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: current['color'] as Color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Étape ${current['num']} : ${current['name']} (${current['folder']})',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: current['color'] as Color,
                                      ),
                                    ),
                                    Text(
                                      current['role'] as String,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            current['desc'] as String,
                            style: TextStyle(color: Colors.grey[700], fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Module fonctionnel exact de l'étape
                  _buildStepExecutionWidget(_activeStep, auth),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  ),
);
  }

  Widget _buildStepExecutionWidget(int step, AuthSessionProvider auth) {
    switch (step) {
      case 0: // Maryam
        return Column(
          children: [
            VisitorGuard(
              protectedChild: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: Row(
                  children: [
                    AppSvgIcons.unlock(color: Colors.green, size: 24),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Accès Création déverrouillé car un utilisateur est connecté !')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                VisitorGuard.navigateToLogin(context);
              },
              child: const Text('Tester redirection vers Login (Siddick)'),
            ),
          ],
        );

      case 1: // Siddick
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              icon: AppSvgIcons.user(color: Colors.white, size: 18),
              label: const Text('Ouvrir l\'Écran de Connexion (Siddick)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('Identifiants préconfigurés pour la promotion : demo / password123'),
              ),
            ),
          ],
        );

      case 2: // Edena
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Démonstration des règles syntaxiques côté mobile :', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _validationRow('', '123', 'Identifiant vide + MDP court', false),
                _validationRow('ab', 'password', 'Identifiant trop court (2 lettres)', false),
                _validationRow('demo', '12345', 'Mot de passe trop court (< 6)', false),
                _validationRow('demo', 'password123', 'Identifiants conformes', true),
              ],
            ),
          ),
        );

      case 3: // Ayouba
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Test de l\'endpoint POST /auth/login (Ayouba) :', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    final res = await AuthHttpClient.login('demo', 'faux_mot_de_passe');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Résultat mauvais MDP : ${res.error} (401 Rejeté)'), backgroundColor: Colors.red),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], foregroundColor: Colors.white),
                  child: const Text('Simuler mauvais mot de passe -> 401'),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    final res = await AuthHttpClient.login('demo', 'password123');
                    if (context.mounted) {
                      if (res.success) {
                        auth.storeToken(
                          token: res.token!,
                          username: res.username!,
                          userId: res.userId,
                          jti: res.jti!,
                          expiresIn: res.expiresIn!,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Résultat bon MDP : 200 OK (Connecté en tant que ${res.username})'), backgroundColor: Colors.green),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white),
                  child: const Text('Simuler bons identifiants -> 200 OK'),
                ),
              ],
            ),
          ),
        );

      case 4: // Faiza
        return TokenInspector(
          token: auth.token ?? 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJkZW1vLXVzZXItMDAxIiwidXNlcm5hbWUiOiJkZW1vIiwianRpIjoiOGQyZi00MWUxLWI4OGMiLCJpYXQiOjE3MzA5MDAwMDAsImV4cCI6MTczMDkwMzYwMH0.Faiza_Signature_Exemple',
        );

      case 5: // Julien
        return const TokenCountdown();

      case 6: // Nguetche
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('État de la session en RAM (Provider) :', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Statut : ${auth.isAuthenticated ? "[Connecté]" : "[Déconnecté / Mode Visiteur]"}'),
                Text('Utilisateur : ${auth.username ?? "Aucun"}'),
                Text('Identifiant utilisateur (ID) : ${auth.userId ?? "Non défini"}'),
                Text('Jeton en mémoire vive : ${auth.tokenPreview}'),
                Text('Date d\'expiration : ${auth.expiresAt?.toIso8601String() ?? "N/A"}'),
                const Divider(),
                const Text(
                  'Note technique : Ce token est stocké dans AuthSessionProvider (mémoire vive). Aucun conflit avec le stockage persistant réservé au groupe RSI 3.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        );

      case 7: // Kratos
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Inspecteur d\'en-tête Authorization (Kratos) :', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  color: Colors.grey[900],
                  child: Text(
                    AuthorizedHttpClient(token: auth.token).headerPreview,
                    style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Toutes les requêtes vers /api/signalements emportent cet en-tête automatiquement.', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        );

      case 8: // Moubeke
        return const ProtectedSignalementSender();

      case 9: // Sakinatou
        return Column(
          children: [
            ProtectedResponseHandler(
              status: auth.isAuthenticated ? ProtectedResponseStatus.accepted201 : ProtectedResponseStatus.rejected401,
              detail: auth.isAuthenticated
                  ? 'Le token de l\'utilisateur ${auth.username} est valide -> Signalement enregistré avec statut 201.'
                  : 'Aucun jeton valide fourni -> Rejet direct avec statut 401.',
            ),
          ],
        );

      case 10: // Ita
        return LogoutButtonWidget(
          onLoggedOut: (revoked) {
            setState(() {
              _lastRevokedToken = revoked;
            });
          },
        );

      case 11: // Tres_Simple
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PostLogoutTestWidget(revokedToken: _lastRevokedToken),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Fiche Livrable RSI 2 & Schéma', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    SizedBox(height: 6),
                    Text('• Fiche d\'une page générée dans : 12_Tres_Simple/FICHE_RSI2.md'),
                    Text('• Schéma complet du parcours de connexion en Mermaid intégré'),
                    Text('• Les 12 dossiers sont synchronisés sans aucun doublon technique.'),
                  ],
                ),
              ),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _validationRow(String u, String p, String label, bool expectedValid) {
    final v = ClientValidator.validate(u, p);
    final ok = v.isValid == expectedValid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          ok
              ? AppSvgIcons.check(color: Colors.green, size: 16)
              : AppSvgIcons.warning(color: Colors.red, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label -> ${v.isValid ? "Valide" : v.error}',
              style: TextStyle(fontSize: 12, color: ok ? Colors.black87 : Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
