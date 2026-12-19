// =============================================================
//  A2, A4, A5 — RÉACTIONS, URGENCE & ROUTAGE SERVICE COMPÉTENT
//  Design pills moderne compatible thème clair / sombre
// =============================================================
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_svg_icons.dart';

class A2ReactionBar extends StatelessWidget {
  final int jaime;
  final int naimePas;
  final int insister;
  final String? userReaction;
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
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _buildReactionButton(
          context: context,
          label: 'J\'aime',
          count: jaime,
          reactionKey: 'jaime',
          icon: AppSvgIcons.thumbUp(
            color: userReaction == 'jaime' ? AppColors.primary : muted,
            size: 15,
          ),
          isSelected: userReaction == 'jaime',
          activeColor: AppColors.primary,
        ),
        _buildReactionButton(
          context: context,
          label: 'Non',
          count: naimePas,
          reactionKey: 'naime_pas',
          icon: AppSvgIcons.thumbDown(
            color: userReaction == 'naime_pas' ? Theme.of(context).colorScheme.onSurface : muted,
            size: 15,
          ),
          isSelected: userReaction == 'naime_pas',
          activeColor: Theme.of(context).colorScheme.onSurface,
        ),
        _buildReactionButton(
          context: context,
          label: 'Insister',
          count: insister,
          reactionKey: 'insister',
          icon: AppSvgIcons.insister(
            color: userReaction == 'insister' ? AppColors.warning : muted,
            size: 15,
          ),
          isSelected: userReaction == 'insister',
          activeColor: AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildReactionButton({
    required BuildContext context,
    required String label,
    required int count,
    required String reactionKey,
    required Widget icon,
    required bool isSelected,
    required Color activeColor,
  }) {
    final theme = Theme.of(context);
    final border = isSelected
        ? activeColor
        : theme.colorScheme.outline.withValues(alpha: 0.9);
    final bg = isSelected
        ? activeColor.withValues(alpha: 0.13)
        : theme.colorScheme.surfaceContainerHighest;

    return InkWell(
      onTap: () => onReact?.call(reactionKey),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: border, width: isSelected ? 1.3 : 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? activeColor : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class A4UrgenceBadge extends StatelessWidget {
  final String urgence;

  const A4UrgenceBadge({super.key, required this.urgence});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.urgenceColor(urgence);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSvgIcons.warning(color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            urgence.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class A5ServiceBadge extends StatelessWidget {
  final String service;

  const A5ServiceBadge({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.serviceColor(service);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSvgIcons.service(service, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            service,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
