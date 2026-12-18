// =============================================================
//  06_JULIEN — Compte à rebours de validité du jeton (Token TTL)
//  Étape 6 du flux RSI 2
// =============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Nguetche/auth_session_provider.dart';

class TokenCountdown extends StatefulWidget {
  const TokenCountdown({super.key});

  @override
  State<TokenCountdown> createState() => _TokenCountdownState();
}

class _TokenCountdownState extends State<TokenCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthSessionProvider>(
      builder: (context, auth, _) {
        if (!auth.isAuthenticated) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text('Aucun jeton actif. Connectez-vous pour voir le compte à rebours.'),
            ),
          );
        }

        final remaining = auth.timeRemaining;
        final totalSeconds = 10.0;
        final pct = (remaining.inSeconds / totalSeconds).clamp(0.0, 1.0);
        final color = pct > 0.4 ? Colors.green : (pct > 0.15 ? Colors.orange : Colors.red);

        final min = (remaining.inMinutes % 60).toString().padLeft(2, '0');
        final sec = (remaining.inSeconds % 60).toString().padLeft(2, '0');

        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer, color: color),
                    const SizedBox(width: 8),
                    Text(
                      'Julien — Durée de validité (TTL)',
                      style: TextStyle(fontWeight: FontWeight.bold, color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 10,
                    backgroundColor: Colors.grey[200],
                    color: color,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Temps restant : $min:$sec',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
                    ),
                    Text(
                      '${(pct * 100).toStringAsFixed(1)} % restant',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
                if (auth.isExpired)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Attention : Jeton expiré ! Reconnexion obligatoire.',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
