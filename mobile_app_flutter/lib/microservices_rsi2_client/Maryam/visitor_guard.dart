// =============================================================
//  01_MARYAM — Contrôle d'accès Mode Visiteur
//  Étape 1 du flux RSI 2
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';
import '../Siddick/login_screen.dart';

class VisitorGuard extends StatelessWidget {
  final Widget protectedChild;
  final String actionLabel;

  const VisitorGuard({
    super.key,
    required this.protectedChild,
    this.actionLabel = 'créer un signalement',
  });

  static void navigateToLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthSessionProvider>(
      builder: (context, auth, _) {
        if (auth.isAuthenticated) {
          return protectedChild;
        }
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lock_person, size: 54, color: Colors.orange),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Mode Visiteur Actif',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'La consultation de la liste et de la carte est libre sans compte.\nCependant, une connexion est obligatoire pour $actionLabel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[700], fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => navigateToLogin(context),
                      icon: const Icon(Icons.login),
                      label: const Text('Se connecter maintenant'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
