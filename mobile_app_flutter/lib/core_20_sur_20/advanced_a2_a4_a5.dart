// =============================================================
//  A2, A4, A5 — FONCTIONNALITÉS AVANCÉES DU PROJET ACADÉMIQUE
//  A2 : Réactions uniques (Aimer, Ne pas aimer, Insister)
//  A4 : Niveau d'urgence (Faible, Moyen, Critique)
//  A5 : Routage automatique vers le service compétent (Mairie, Police, etc.)
//  100% SANS EMOJI — Rendu pur en icônes vectorielles SVG
// =============================================================
import 'package:flutter/material.dart';
import '../widgets/app_svg_icons.dart';

// ───────────────────────────────────────────
//  A2 — Barre de Réactions Uniques (Aimer, Ne pas aimer, Insister)
// ───────────────────────────────────────────
class A2ReactionBar extends StatelessWidget {
  final int jaime;
  final int naimePas;
  final int insister;
  final String? userReaction; // 'jaime', 'naime_pas', 'insister' ou null
  final Function(String reaction)? onReact;

  const A2ReactionBar({
    super.key,
    required this.jaime,
    required this.naimePas,
    required this.insister,
    this.userReaction,
    this.onReact,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildReactionButton(
          label: 'Aimer',
          count: jaime,
          reactionKey: 'jaime',
          icon: AppSvgIcons.thumbUp(
            color: userReaction == 'jaime' ? const Color(0xFF1976D2) : Colors.grey[700]!,
            size: 16,
          ),
          isSelected: userReaction == 'jaime',
          activeColor: const Color(0xFF1976D2),
        ),
        const SizedBox(width: 8),
        _buildReactionButton(
          label: 'Ne pas aimer',
          count: naimePas,
          reactionKey: 'naime_pas',
          icon: AppSvgIcons.thumbDown(
            color: userReaction == 'naime_pas' ? Colors.grey[900]! : Colors.grey[700]!,
            size: 16,
          ),
          isSelected: userReaction == 'naime_pas',
          activeColor: Colors.grey[800]!,
        ),
        const SizedBox(width: 8),
        _buildReactionButton(
          label: 'Insister',
          count: insister,
          reactionKey: 'insister',
          icon: AppSvgIcons.insister(
            color: userReaction == 'insister' ? const Color(0xFFE65100) : Colors.grey[700]!,
            size: 16,
          ),
          isSelected: userReaction == 'insister',
          activeColor: const Color(0xFFE65100),
        ),
      ],
    );
  }

  Widget _buildReactionButton({
    required String label,
    required int count,
    required String reactionKey,
    required Widget icon,
    required bool isSelected,
    required Color activeColor,
  }) {
    return InkWell(
      onTap: () => onReact?.call(reactionKey),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.15) : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey[300]!,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : Colors.grey[800],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────
//  A4 — Badge Niveau d'Urgence (Faible, Moyen, Critique)
// ───────────────────────────────────────────
class A4UrgenceBadge extends StatelessWidget {
  final String urgence;

  const A4UrgenceBadge({super.key, required this.urgence});

  Color get _color {
    switch (urgence.toLowerCase()) {
      case 'critique': return const Color(0xFFD32F2F);
      case 'moyen': return const Color(0xFFF57C00);
      default: return const Color(0xFF2E7D32);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _color, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSvgIcons.warning(color: _color, size: 13),
          const SizedBox(width: 4),
          Text(
            urgence.toUpperCase(),
            style: TextStyle(color: _color, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────
//  A5 — Badge du Service Compétent Associé (Routage Automatique)
// ───────────────────────────────────────────
class A5ServiceBadge extends StatelessWidget {
  final String service;

  const A5ServiceBadge({super.key, required this.service});

  static Color _getServiceColor(String service) {
    switch (service) {
      case 'Police': return const Color(0xFF1565C0);
      case 'Sapeurs-pompiers': return const Color(0xFFD32F2F);
      case 'Collecte des déchets': return const Color(0xFF2E7D32);
      case 'Opérateur téléphonique': return const Color(0xFF6A1B9A);
      case 'Mairie':
      default: return const Color(0xFF00838F);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getServiceColor(service);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSvgIcons.service(service, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            service,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
