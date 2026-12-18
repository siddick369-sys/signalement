// =============================================================
//  10_SAKINATOU — Gestion de la réponse protégée (201 Created vs 401 Unauthorized)
//  Étape 10 du flux RSI 2
// =============================================================
import 'package:flutter/material.dart';

enum ProtectedResponseStatus { idle, accepted201, rejected401, networkError }

class ProtectedResponseHandler extends StatelessWidget {
  final ProtectedResponseStatus status;
  final String? detail;

  const ProtectedResponseHandler({super.key, required this.status, this.detail});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case ProtectedResponseStatus.accepted201:
        return _buildCard(
          icon: Icons.check_circle_outline,
          color: Colors.green,
          title: '201 Created — Requête Acceptée',
          description: 'Le serveur backend a validé la signature du jeton, son expiration et vérifié qu\'il n\'était pas révoqué.',
          detail: detail ?? 'Signalement persisté en base de données.',
        );
      case ProtectedResponseStatus.rejected401:
        return _buildCard(
          icon: Icons.cancel_outlined,
          color: Colors.red,
          title: '401 Unauthorized — Accès Refusé',
          description: 'Le serveur a bloqué la requête : jeton absent, falsifié, expiré ou révoqué.',
          detail: detail ?? 'Aucune écriture effectuée dans la base de données.',
        );
      case ProtectedResponseStatus.networkError:
        return _buildCard(
          icon: Icons.wifi_off,
          color: Colors.orange,
          title: 'Erreur Réseau',
          description: 'Impossible de joindre le serveur Flask.',
          detail: detail ?? 'Vérifiez que main_server.py est en cours d\'exécution sur le port 5000.',
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCard({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required String detail,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(description, style: TextStyle(color: Colors.grey[800], fontSize: 12)),
                const SizedBox(height: 4),
                Text('Détail : $detail', style: TextStyle(color: Colors.grey[600], fontSize: 11, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
