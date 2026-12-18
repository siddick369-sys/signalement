// =============================================================
//  11_ITA — Microservice de Déconnexion et Révocation du Jeton (POST /auth/logout)
//  Étape 11 du flux RSI 2
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';
import '../Ayouba/auth_http_client.dart';

class LogoutButtonWidget extends StatefulWidget {
  final Function(String? lastToken)? onLoggedOut;
  const LogoutButtonWidget({super.key, this.onLoggedOut});

  @override
  State<LogoutButtonWidget> createState() => _LogoutButtonWidgetState();
}

class _LogoutButtonWidgetState extends State<LogoutButtonWidget> {
  bool _isLoggingOut = false;
  String? _statusMessage;

  Future<void> _logout() async {
    final auth = context.read<AuthSessionProvider>();
    final currentToken = auth.token;

    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun utilisateur connecté.')),
      );
      return;
    }

    setState(() {
      _isLoggingOut = true;
      _statusMessage = 'Révocation en cours auprès du backend...';
    });

    // 1. Appel au serveur pour révoquer le jti
    if (currentToken != null) {
      await AuthHttpClient.logout(currentToken);
    }

    // 2. Vider la session locale en RAM
    if (mounted) {
      await auth.logout(context);
      widget.onLoggedOut?.call(currentToken);
      setState(() {
        _isLoggingOut = false;
        _statusMessage = '✅ Jeton révoqué côté serveur (table revoked_tokens) et RAM vidée !';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthSessionProvider>(
      builder: (context, auth, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _isLoggingOut ? null : _logout,
              icon: _isLoggingOut
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.logout),
              label: Text(_isLoggingOut ? 'Déconnexion...' : 'Étape 11 : Se Déconnecter & Révoquer le Jeton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusMessage!,
                style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        );
      },
    );
  }
}
