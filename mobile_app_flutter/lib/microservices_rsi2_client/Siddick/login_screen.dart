// =============================================================
//  02_SIDDICK — Interface de l'écran de connexion (UI Login)
//  Étape 2 du flux RSI 2
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';
import '../Edena/client_validator.dart';
import '../Ayouba/auth_http_client.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController(text: 'demo');
  final _passwordCtrl = TextEditingController(text: 'password123');
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _submit() async {
    setState(() { _errorMessage = null; });

    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;

    // Étape 3 — Edena : validation locale
    final validation = ClientValidator.validate(username, password);
    if (!validation.isValid) {
      setState(() { _errorMessage = validation.error; });
      return;
    }

    setState(() { _isLoading = true; });

    // Étape 4 — Ayouba : envoi réseau
    final result = await AuthHttpClient.login(username, password);
    setState(() { _isLoading = false; });

    if (result.success && mounted) {
      // Étape 7 — Nguetche + RSI 3 : sauvegarde sécurisée et mise en session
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
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bienvenue ${result.username} ! Vous êtes connecté.'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      setState(() {
        _errorMessage = result.error ?? 'Identifiant ou mot de passe incorrect';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connexion Utilisateur'),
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
                  const Icon(Icons.account_circle, size: 72, color: Color(0xFF1976D2)),
                  const SizedBox(height: 12),
                  const Text(
                    'Authentification RSI 2',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Connectez-vous pour pouvoir créer un signalement',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  // Champ Identifiant
                  TextFormField(
                    controller: _usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Identifiant',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Champ Mot de passe avec basculement du masquage
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      prefixIcon: const Icon(Icons.lock),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Affichage de l'erreur
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(10),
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
                  const SizedBox(height: 20),
                  // Bouton soumission avec spinner
                  SizedBox(
                    height: 48,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton.icon(
                            onPressed: _submit,
                            icon: const Icon(Icons.login),
                            label: const Text('Se connecter', style: TextStyle(fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1976D2),
                              foregroundColor: Colors.white,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  // Lien vers l'écran d'inscription (Pas de compte ? S'inscrire)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Pas de compte ?',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen()),
                          );
                        },
                        child: const Text(
                          'S\'inscrire',
                          style: TextStyle(
                            color: Color(0xFF1976D2),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Compte de test officiel : demo / password123',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF1976D2), fontSize: 12, fontWeight: FontWeight.w500),
                    ),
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
