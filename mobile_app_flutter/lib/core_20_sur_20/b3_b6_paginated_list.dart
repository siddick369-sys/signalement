// =============================================================
//  B3 + B6 — Liste paginée avec images asynchrones non-bloquantes
//  Intègre l'apparition en temps réel, l'unicité des réactions (A2)
//  et la suppression exclusive par le créateur
//  100% SANS EMOJI — Icônes vectorielles SVG
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/signalements_provider.dart';
import '../widgets/app_svg_icons.dart';
import '../widgets/app_photo_gallery.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Maryam/visitor_guard.dart';
import 'advanced_a2_a4_a5.dart';

class SignalementsListPage extends StatefulWidget {
  const SignalementsListPage({super.key});

  @override
  State<SignalementsListPage> createState() => _SignalementsListPageState();
}

class _SignalementsListPageState extends State<SignalementsListPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthSessionProvider>();
      context.read<SignalementsProvider>().fetchSignalements(token: auth.token);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      final auth = context.read<AuthSessionProvider>();
      context.read<SignalementsProvider>().loadMore(token: auth.token);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final sigProvider = context.watch<SignalementsProvider>();
    final items = sigProvider.items;

    if (sigProvider.isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              sigProvider.errorMessage != null
                  ? AppSvgIcons.warning(color: Colors.orange, size: 48)
                  : AppSvgIcons.location(color: Colors.grey, size: 48),
              const SizedBox(height: 12),
              Text(
                sigProvider.errorMessage ?? 'Aucun signalement enregistré à Ngaoundéré.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: sigProvider.errorMessage != null ? Colors.red[700] : Colors.grey,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => sigProvider.fetchSignalements(token: auth.token),
                icon: AppSvgIcons.gps(color: Colors.white, size: 16),
                label: Text(sigProvider.errorMessage != null ? 'Réessayer' : 'Actualiser'),
              ),
            ],
          ),
        ),
      );
    }

    final int extraFooter = (sigProvider.isLoadingMore || !sigProvider.hasMore) ? 1 : 0;
    final int hasBanner = sigProvider.errorMessage != null ? 1 : 0;

    return RefreshIndicator(
      onRefresh: () => sigProvider.fetchSignalements(token: auth.token),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length + hasBanner + extraFooter,
            itemBuilder: (ctx, rawIndex) {
          if (hasBanner == 1 && rawIndex == 0) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                children: [
                  AppSvgIcons.warning(color: Colors.orange[800]!, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sigProvider.errorMessage!,
                      style: TextStyle(fontSize: 12, color: Colors.orange[900]),
                    ),
                  ),
                  TextButton(
                    onPressed: () => sigProvider.fetchSignalements(token: auth.token),
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }

          final i = rawIndex - hasBanner;
          if (i >= items.length) {
            if (sigProvider.isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  'Fin de la liste (${items.length} signalement(s))',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ),
            );
          }

          final sig = items[i];
          final bool isCreator = auth.isAuthenticated &&
              auth.userId != null &&
              auth.userId!.isNotEmpty &&
              auth.userId == sig.userId;

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icône du service compétent
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(child: AppSvgIcons.service(sig.serviceCompetent, size: 24)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    sig.titre,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // BOUTON DE SUPPRESSION : VISIBLE EXCLUSIVEMENT PAR LE CRÉATEUR
                                if (isCreator)
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: AppSvgIcons.delete(color: const Color(0xFFD32F2F), size: 20),
                                    tooltip: 'Supprimer mon signalement (Créateur uniquement)',
                                    onPressed: () => _confirmDelete(context, sig.id),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sig.description,
                              style: TextStyle(color: Colors.grey[700], fontSize: 13),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // GALERIE MULTI-PHOTOS ASYNCHRONE DANS LA CARTE DU SIGNALEMENT (B6 & MULTI-UPLOAD)
                  if (sig.allPhotos.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    AppPhotoGallery(
                      photos: sig.allPhotos,
                      height: 160,
                    ),
                  ],
                  const SizedBox(height: 8),

                  // Badges A4 (Urgence) & A5 (Routage Service) + Coordonnées GPS sans débordement
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      A4UrgenceBadge(urgence: sig.urgence),
                      A5ServiceBadge(service: sig.serviceCompetent),
                      Text(
                        'Ngaoundéré (${sig.latitude.toStringAsFixed(3)}, ${sig.longitude.toStringAsFixed(3)})',
                        style: TextStyle(color: Colors.grey[600], fontSize: 10, fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  const SizedBox(height: 6),

                  // Barre de réactions (A2) avec gestion d'unicité
                  A2ReactionBar(
                    jaime: sig.reactionsJaime,
                    naimePas: sig.reactionsNaimePas,
                    insister: sig.reactionsInsister,
                    userReaction: sig.userReaction,
                    onReact: (reactionKey) {
                      if (!auth.isAuthenticated) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Connexion requise pour réagir à un signalement.'),
                            action: SnackBarAction(
                              label: 'Se connecter',
                              onPressed: () => VisitorGuard.navigateToLogin(context),
                            ),
                          ),
                        );
                        return;
                      }

                      sigProvider.reactToSignalement(
                        id: sig.id,
                        reaction: reactionKey,
                        token: auth.token!,
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  ),
);
  }

  void _confirmDelete(BuildContext context, String signalementId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            AppSvgIcons.delete(color: Colors.red, size: 22),
            const SizedBox(width: 10),
            const Text('Suppression', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
        content: const Text(
          'Êtes-vous sûr de vouloir supprimer définitivement ce signalement ?\nCette action est réservée à son créateur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700], foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final auth = context.read<AuthSessionProvider>();
              final success = await context.read<SignalementsProvider>().deleteSignalement(
                id: signalementId,
                token: auth.token ?? '',
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Signalement supprimé avec succès.' : 'Échec de la suppression.'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Confirmer la suppression'),
          ),
        ],
      ),
    );
  }
}
