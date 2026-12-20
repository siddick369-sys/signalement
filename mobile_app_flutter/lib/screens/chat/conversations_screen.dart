// =============================================================
//  LOT F — Liste des conversations privées (avec consentement obligatoire)
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../services/p7_api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui_components.dart';
import 'chat_detail_screen.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthSessionProvider>();
    if (!auth.isAuthenticated) {
      setState(() {
        _loading = false;
        _error = 'Connectez-vous pour accéder à vos conversations privées.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = P7ApiService(token: auth.token);
      final list = await api.listConversations();
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _respond(String convId, String decision) async {
    final auth = context.read<AuthSessionProvider>();
    try {
      await P7ApiService(token: auth.token).respondConversation(convId, decision);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(decision == 'accept' ? 'Demande acceptée.' : 'Demande refusée.'),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  String _statusLabel(String status) => switch (status) {
        'pending' => 'En attente de consentement',
        'accepted' => 'Active',
        'rejected' => 'Refusée',
        'closed' => 'Fermée',
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final theme = Theme.of(context);
    final myId = auth.userId ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages privés'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.chat_bubble_outline,
                  title: 'Messagerie indisponible',
                  message: _error!,
                  actionLabel: auth.isAuthenticated ? 'Réessayer' : null,
                  onAction: auth.isAuthenticated ? _load : null,
                )
              : _conversations.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.forum_outlined,
                      title: 'Aucune conversation',
                      message:
                          'Envoyez une demande de conversation depuis un signalement pour échanger avec son auteur.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _conversations.length,
                        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final conv = _conversations[index];
                          final isRequester = conv['requester_id'] == myId;
                          final otherName = (isRequester
                                  ? conv['recipient_username']
                                  : conv['requester_username'])
                              ?.toString() ?? 'Citoyen';
                          final otherId = (isRequester
                                  ? conv['recipient_id']
                                  : conv['requester_id'])
                              ?.toString() ?? '';
                          final status = conv['status']?.toString() ?? 'pending';
                          final unread = (conv['unread_count'] as num?)?.toInt() ?? 0;
                          final isPendingForMe = status == 'pending' && !isRequester;
                          final lastMsg = conv['last_message'] as Map?;

                          return AppSurfaceCard(
                            onTap: status == 'accepted' || status == 'closed'
                                ? () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatDetailScreen(
                                          conversationId: conv['id'].toString(),
                                          otherUsername: otherName,
                                          otherUserId: otherId,
                                          initialStatus: status,
                                        ),
                                      ),
                                    );
                                    _load();
                                  }
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
                                      child: Text(
                                        otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            otherName,
                                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            lastMsg != null
                                                ? lastMsg['body'].toString()
                                                : _statusLabel(status),
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (unread > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary,
                                          borderRadius: BorderRadius.circular(AppRadius.pill),
                                        ),
                                        child: Text(
                                          '$unread',
                                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                  ],
                                ),
                                if (isPendingForMe) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      OutlinedButton(
                                        onPressed: () => _respond(conv['id'].toString(), 'reject'),
                                        child: const Text('Refuser'),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      ElevatedButton(
                                        onPressed: () => _respond(conv['id'].toString(), 'accept'),
                                        child: const Text('Accepter'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
