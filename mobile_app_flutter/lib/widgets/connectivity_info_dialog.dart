// =============================================================
//  FENÊTRE D'INFORMATION CONNECTIVITÉ AU LANCEMENT (PHASE 7)
//  Design Material 3 cohérent — Aucun blocage inutile ni boucle infinie
// =============================================================
import 'package:flutter/material.dart';

import '../services/connectivity_service.dart';

Future<bool> showConnectivityInfoDialog(
  BuildContext context, {
  required ConnectivityService service,
  required ConnectivityCheckResult initialResult,
}) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _ConnectivityInfoDialog(
      service: service,
      initialResult: initialResult,
    ),
  );
  return res ?? false;
}

class _ConnectivityInfoDialog extends StatefulWidget {
  const _ConnectivityInfoDialog({
    required this.service,
    required this.initialResult,
  });

  final ConnectivityService service;
  final ConnectivityCheckResult initialResult;

  @override
  State<_ConnectivityInfoDialog> createState() =>
      _ConnectivityInfoDialogState();
}

class _ConnectivityInfoDialogState extends State<_ConnectivityInfoDialog> {
  late ConnectivityCheckResult _current;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _current = widget.initialResult;
  }

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    // Délai généreux au retry pour laisser le temps à Render de sortir de veille
    final next = await widget.service.checkBackendHealth(
      timeout: const Duration(seconds: 20),
    );
    if (!mounted) return;
    setState(() {
      _current = next;
      _retrying = false;
    });

    if (next.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connexion rétablie — chargement des données en cours.'),
          backgroundColor: Color(0xFF2E7D32),
          duration: Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWaking =
        _current.status == BackendConnectivityStatus.serverWakingUp;
    final isNoNet = _current.status == BackendConnectivityStatus.noInternet;

    final Color badgeColor = isWaking
        ? const Color(0xFFF57C00)
        : (isNoNet ? const Color(0xFFD32F2F) : const Color(0xFF1976D2));
    final IconData badgeIcon = isWaking
        ? Icons.cloud_sync_outlined
        : (isNoNet ? Icons.wifi_off_rounded : Icons.cloud_off_rounded);
    final String stateLabel = isWaking
        ? 'Serveur en cours de réveil'
        : (isNoNet ? 'Connexion Internet absente' : 'Serveur indisponible');

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: badgeColor.withValues(alpha: 0.12),
            child: Icon(badgeIcon, color: badgeColor, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Connexion Internet requise',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                stateLabel,
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Pour accéder aux fonctionnalités en ligne de Signalement Urbain, veuillez activer votre connexion Internet (Wi-Fi ou données mobiles). Une connexion au serveur est nécessaire pour consulter les signalements, vous authentifier et synchroniser vos données.',
              style: TextStyle(fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 10),
            Text(
              _current.message,
              style: TextStyle(fontSize: 12, color: Colors.grey[700], height: 1.35),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2F1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.offline_pin_outlined, size: 18, color: Color(0xFF00695C)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode hors ligne (B8) : vos données locales sont conservées et les signalements en attente seront synchronisés automatiquement dès le retour de la connexion.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF004D40), height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      actions: [
        TextButton(
          onPressed: _retrying ? null : () => Navigator.of(context).pop(false),
          child: const Text('Continuer en mode hors ligne'),
        ),
        ElevatedButton.icon(
          onPressed: _retrying ? null : _retry,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1976D2),
            foregroundColor: Colors.white,
          ),
          icon: _retrying
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.refresh, size: 18),
          label: Text(_retrying ? 'Vérification...' : 'Réessayer'),
        ),
      ],
    );
  }
}
