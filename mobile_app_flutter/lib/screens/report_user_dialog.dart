// =============================================================
//  LOT G — Dialogue « Signaler cet utilisateur »
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../services/p7_api_service.dart';
import '../theme/app_theme.dart';

Future<void> showReportUserDialog(BuildContext context, String userId, String username) async {
  String reason = 'harcelement';
  final descCtrl = TextEditingController();
  const reasons = {
    'harcelement': 'Harcèlement',
    'insultes': 'Insultes ou comportement abusif',
    'spam': 'Spam',
    'usurpation': 'Usurpation d\'identité',
    'contenu_inapproprie': 'Contenu inapproprié',
    'escroquerie': 'Tentative d\'escroquerie',
    'autre': 'Autre',
  };

  final submitted = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('Signaler $username'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                decoration: const InputDecoration(labelText: 'Motif'),
                items: reasons.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => reason = v ?? 'autre'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Description complémentaire (optionnelle)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    ),
  );

  if (submitted != true || !context.mounted) return;
  final auth = context.read<AuthSessionProvider>();
  try {
    await P7ApiService(token: auth.token).reportUser(
      reportedUserId: userId,
      reason: reason,
      description: descCtrl.text.trim(),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signalement transmis à l\'équipe de modération.')),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
  }
}
