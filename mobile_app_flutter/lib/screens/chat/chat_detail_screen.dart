// =============================================================
//  LOT F — Détail d'une conversation privée
//  Polling intelligent uniquement lorsque l'écran est ouvert (compatible Render Free)
// =============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../../services/p7_api_service.dart';
import '../../theme/app_theme.dart';
import '../report_user_dialog.dart';

class ChatDetailScreen extends StatefulWidget {
  final String conversationId;
  final String otherUsername;
  final String otherUserId;
  final String initialStatus;

  const ChatDetailScreen({
    super.key,
    required this.conversationId,
    required this.otherUsername,
    required this.otherUserId,
    required this.initialStatus,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  String _status = 'accepted';
  bool _loading = true;
  bool _sending = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _fetchMessages();
    // Polling contrôlé (10s) arrêté automatiquement dans dispose()
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && _status == 'accepted') _fetchMessages(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    final auth = context.read<AuthSessionProvider>();
    if (!silent) setState(() => _loading = true);
    try {
      final res = await P7ApiService(token: auth.token).listMessages(widget.conversationId);
      if (!mounted) return;
      final list = (res['messages'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _messages = list;
        _status = res['status']?.toString() ?? _status;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending || _status != 'accepted') return;
    final auth = context.read<AuthSessionProvider>();
    setState(() => _sending = true);
    try {
      final sent = await P7ApiService(token: auth.token).sendMessage(widget.conversationId, text);
      if (!mounted) return;
      _msgCtrl.clear();
      setState(() {
        _messages.add(sent);
        _sending = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _blockUser() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bloquer cet utilisateur ?'),
        content: Text('${widget.otherUsername} ne pourra plus vous contacter.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bloquer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final auth = context.read<AuthSessionProvider>();
    try {
      await P7ApiService(token: auth.token).blockUser(widget.otherUserId);
      if (!mounted) return;
      setState(() => _status = 'closed');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Utilisateur bloqué.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final theme = Theme.of(context);
    final myId = auth.userId ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.otherUsername),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'block') await _blockUser();
              if (value == 'report' && context.mounted) {
                await showReportUserDialog(context, widget.otherUserId, widget.otherUsername);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('Signaler cet utilisateur')),
              PopupMenuItem(value: 'block', child: Text('Bloquer')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_status != 'accepted')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              color: theme.colorScheme.error.withValues(alpha: 0.12),
              child: Text(
                _status == 'closed'
                    ? 'Cette conversation est fermée.'
                    : 'Le consentement mutuel est requis pour envoyer des messages.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: theme.colorScheme.error),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          'Aucun message pour le moment.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final m = _messages[index];
                          final isMe = m['sender_id'] == myId;
                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                m['body']?.toString() ?? '',
                                style: TextStyle(
                                  color: isMe ? Colors.white : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_status == 'accepted')
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Écrire un message...',
                          isDense: true,
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
