// =============================================================
//  INSCRIPTION UTILISATEUR — Module d'enregistrement de compte
//  Complément d'authentification pour le groupe RSI 2
//  Permet à un nouvel utilisateur de créer son compte avec :
//  - Validation locale préalable (min 3 caractères, mot de passe min 6, confirmation)
//  - Envoi sécurisé au backend (POST /auth/register)
//  - Connexion automatique immédiate après inscription
//  100% SANS EMOJI — Icônes vectorielles Material & SVG
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';
import '../Edena/client_validator.dart';
import '../Ayouba/auth_http_client.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    setState(() {
      _errorMessage = null;
    });

    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirmPassword = _confirmPasswordCtrl.text;

    // 1. Validation locale côté client (Étape 3 — Edena)
    final validation = ClientValidator.validateRegister(username, password, confirmPassword);
    if (!validation.isValid) {
      setState(() {
        _errorMessage = validation.error;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // 2. Appel réseau vers le backend (POST /auth/register — Ayouba)
    final result = await AuthHttpClient.register(username, password);

    setState(() {
      _isLoading = false;
    });

    if (result.success && mounted) {
      // 3. Mise en session immédiate (Étape 7 — Nguetche + RSI 3)
      final auth = context.read<AuthSessionProvider>();
      final saved = await auth.storeToken(
        token: result.token!,
        username: result.username!,
        userId: result.userId,
        jti: result.jti!,
        expiresIn: result.expiresIn!,
      );
      if (!mounted) return;
      if (!saved) {
        setState(() {
          _errorMessage = auth.storageError ??
              'Erreur lors de la sauvegarde sécurisée de la session';
        });
        return;
      }

      // Fermer l'écran d'inscription (et l'écran de login s'il était dessous)
      Navigator.of(context).popUntil((route) => route.isFirst);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Compte créé avec succès ! Bienvenue ${result.username} !'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      setState(() {
        _errorMessage = result.error ?? 'Erreur lors de la création du compte';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inscription Utilisateur'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Icône d'en-tête Inscription
                  const Icon(
                    Icons.person_add_alt_1_outlined,
                    size: 72,
                    color: Color(0xFF1976D2),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Créer un compte RSI 2',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Inscrivez-vous pour créer et gérer vos signalements urbains à Ngaoundéré',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  // Champ Identifiant (Username)
                  TextFormField(
                    controller: _usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Identifiant / Nom d\'utilisateur',
                      hintText: 'Ex: ousmanou, aissatou...',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Champ Mot de passe
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe (min. 6 caractères)',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Champ Confirmation du Mot de passe
                  TextFormField(
                    controller: _confirmPasswordCtrl,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      prefixIcon: const Icon(Icons.lock_reset),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Message d'erreur
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red[300]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.red, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Bouton soumission d'inscription
                  SizedBox(
                    height: 48,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton.icon(
                            onPressed: _submitRegister,
                            icon: const Icon(Icons.how_to_reg_outlined),
                            label: const Text('Créer mon compte', style: TextStyle(fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1976D2),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),

                  // Lien vers la connexion si l'utilisateur a déjà un compte
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Déjà un compte ?',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Se connecter',
                          style: TextStyle(
                            color: Color(0xFF1976D2),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
