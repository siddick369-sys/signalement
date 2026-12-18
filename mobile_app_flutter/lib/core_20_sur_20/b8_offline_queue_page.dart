// =============================================================
//  B8 — Écran de gestion de la file d'attente hors-ligne
//  Permet de consulter les signalements en attente, voir les erreurs
//  et déclencher manuellement la synchronisation.
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../providers/signalements_provider.dart';
import '../widgets/app_svg_icons.dart';
import 'b2_sqlite_db.dart';
import 'b8_offline_queue.dart';

class B8OfflineQueuePage extends StatefulWidget {
  const B8OfflineQueuePage({super.key});

  @override
  State<B8OfflineQueuePage> createState() => _B8OfflineQueuePageState();
}

class _B8OfflineQueuePageState extends State<B8OfflineQueuePage> {
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  bool _syncing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    setState(() => _loading = true);
    final items = await B2SqliteDb.getPendingSync();
    if (!mounted) return;
    setState(() {
      _pending = items;
      _loading = false;
    });
  }

  Future<void> _syncNow() async {
    final auth = context.read<AuthSessionProvider>();
    final sigProv = context.read<SignalementsProvider>();
    setState(() {
      _syncing = true;
      _statusMessage = null;
    });

    final result = await B8OfflineQueue.syncPending(
      auth.token,
      onSynced: () => sigProv.fetchSignalements(token: auth.token),
    );

    if (!mounted) return;
    setState(() {
      _syncing = false;
      _statusMessage = result.summary;
    });
    await _loadPending();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('File d\'attente hors-ligne (B8)'),
        backgroundColor: const Color(0xFF00796B),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _loading ? null : _loadPending,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _syncing || _pending.isEmpty ? null : _syncNow,
                      icon: _syncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : AppSvgIcons.sync(color: Colors.white, size: 18),
                      label: Text(_syncing
                          ? 'Synchronisation en cours...'
                          : 'Synchroniser maintenant (${_pending.length})'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00796B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.teal[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.teal),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _pending.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppSvgIcons.check(color: Colors.green, size: 48),
                                const SizedBox(height: 12),
                                const Text(
                                  'Aucun signalement en attente de synchronisation.',
                                  style: TextStyle(color: Colors.grey, fontSize: 15),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _pending.length,
                            itemBuilder: (ctx, i) {
                              final item = _pending[i];
                              final err = item['last_error']?.toString();
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: Icon(
                                    err != null ? Icons.error_outline : Icons.schedule,
                                    color: err != null ? Colors.red : Colors.orange,
                                  ),
                                  title: Text(
                                    (item['titre'] ?? 'Sans titre').toString(),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Type: ${item['type']} • Urgence: ${item['urgence']}'),
                                      Text(
                                        err != null
                                            ? 'Échec : $err'
                                            : 'En attente de réseau (SQLite local)',
                                        style: TextStyle(
                                          color: err != null ? Colors.red[700] : Colors.orange[800],
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: err != null
                                      ? IconButton(
                                          icon: const Icon(Icons.refresh, color: Color(0xFF00796B)),
                                          tooltip: 'Réessayer',
                                          onPressed: _syncing ? null : _syncNow,
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
