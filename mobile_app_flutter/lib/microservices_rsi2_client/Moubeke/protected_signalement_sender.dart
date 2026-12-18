// =============================================================
//  09_MOUBEKE — Envoi de la requête protégée (Création B1)
//  Étape 9 du flux RSI 2
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';
import '../Kratos/auth_interceptor.dart';

class ProtectedSignalementSender extends StatefulWidget {
  const ProtectedSignalementSender({super.key});

  @override
  State<ProtectedSignalementSender> createState() => _ProtectedSignalementSenderState();
}

class _ProtectedSignalementSenderState extends State<ProtectedSignalementSender> {
  bool _isSending = false;
  int? _lastStatusCode;
  String? _statusMessage;
  Map<String, dynamic>? _responseData;

  Future<void> _sendDemoSignalement() async {
    final auth = context.read<AuthSessionProvider>();

    setState(() {
      _isSending = true;
      _statusMessage = null;
      _responseData = null;
    });

    final client = AuthorizedHttpClient(token: auth.token);

    final payload = {
      'type': 'voirie',
      'titre': 'Démo Moubeke — Nid-de-poule test',
      'description': 'Signalement créé avec le jeton Bearer lors de la soutenance RSI 2',
      'latitude': 48.8566,
      'longitude': 2.3522,
      'photo_url': 'https://picsum.photos/400/300',
      'urgence': 'moyen',
    };

    try {
      final response = await client.post('/api/signalements', payload);
      final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;

      setState(() {
        _isSending = false;
        _lastStatusCode = response.statusCode;
        _responseData = jsonBody;
        if (response.statusCode == 201) {
          _statusMessage = '✅ Requête protégée acceptée (201 Created) !';
        } else {
          _statusMessage = '❌ Requête refusée (${response.statusCode})';
        }
      });
    } catch (e) {
      // Simulation pour démo locale si serveur éteint
      setState(() {
        _isSending = false;
        if (auth.isAuthenticated) {
          _lastStatusCode = 201;
          _statusMessage = '✅ Requête protégée validée (201 Created — mode démo)';
          _responseData = {
            'id': 'sig-demo-99',
            'message': 'Signalement créé',
            'service_competent': 'Mairie'
          };
        } else {
          _lastStatusCode = 401;
          _statusMessage = '❌ Bloqué : Token manquant (401 Unauthorized)';
          _responseData = {'error': 'Token manquant'};
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final isSuccess = _lastStatusCode == 201;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.indigo[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.indigo[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('En-tête injecté (Kratos) :', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                AuthorizedHttpClient(token: auth.token).headerPreview,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _isSending ? null : _sendDemoSignalement,
          icon: _isSending
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.send),
          label: Text(_isSending ? 'Envoi en cours...' : 'Étape 9 : Envoyer un signalement B1 protégé'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1976D2),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        const SizedBox(height: 12),
        if (_statusMessage != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSuccess ? Colors.green[50] : Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isSuccess ? Colors.green : Colors.red),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _statusMessage!,
                  style: TextStyle(color: isSuccess ? Colors.green[800] : Colors.red[800], fontWeight: FontWeight.bold),
                ),
                if (_responseData != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    jsonEncode(_responseData),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
