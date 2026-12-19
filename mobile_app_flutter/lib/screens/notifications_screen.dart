// =============================================================
//  P3.2 — NOTIFICATIONS IN-APP À LA DEMANDE (Zéro polling)
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../models/signalement_lifecycle.dart';
import '../services/secure_http/secure_http.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';
import 'signalement_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthSessionProvider>();
    try {
      final resp = await SecureHttp.client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/api/notifications?page=1&per_page=30'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer ${auth.token ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final raw = data['notifications'] as List? ?? [];
        setState(() {
          _items = raw.cast<Map<String, dynamic>>();
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Impossible de charger les notifications (HTTP ${resp.statusCode}).';
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Mode hors ligne : notifications indisponibles.';
        _loading = false;
      });
    }
  }

  String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year} à ${two(parsed.hour)}:${two(parsed.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes notifications'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.notifications_off_outlined,
                  iconColor: AppColors.warning,
                  title: 'Chargement impossible',
                  message: _error!,
                  actionLabel: 'Réessayer',
                  onAction: _load,
                )
              : _items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.notifications_none_rounded,
                      title: 'Aucune notification',
                      message: 'Les évolutions de statut de vos signalements apparaîtront ici.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (ctx, i) {
                              final n = _items[i];
                              final newStatus = n['new_status']?.toString() ?? 'RECEIVED';
                              final color = SignalementLifecycle.color(newStatus);
                              return AppSurfaceCard(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                onTap: () {
                                  final sid = n['signalement_id']?.toString() ?? '';
                                  if (sid.isNotEmpty) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SignalementDetailScreen(signalementId: sid),
                                      ),
                                    );
                                  }
                                },
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(AppRadius.md),
                                      ),
                                      child: Icon(SignalementLifecycle.icon(newStatus), color: color, size: 20),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            n['signalement_titre']?.toString() ?? 'Signalement',
                                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Nouveau statut : ${n['new_status_label'] ?? SignalementLifecycle.label(newStatus)}',
                                            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12.5),
                                          ),
                                          if ((n['reason'] ?? n['comment']) != null) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              (n['reason'] ?? n['comment']).toString(),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                          const SizedBox(height: 4),
                                          Text(
                                            _formatDate(n['created_at']?.toString() ?? ''),
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
    );
  }
}
