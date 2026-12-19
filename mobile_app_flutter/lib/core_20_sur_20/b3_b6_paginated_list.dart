// =============================================================
//  B3 + B6 — Liste paginée avec images asynchrones non-bloquantes
//  Intègre l'apparition en temps réel, l'unicité des réactions (A2)
//  et la suppression exclusive par le créateur
//  100% SANS EMOJI — Icônes vectorielles SVG
// =============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/signalement_lifecycle.dart';
import '../providers/signalements_provider.dart';
import '../screens/signalement_detail_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_svg_icons.dart';
import '../widgets/app_photo_gallery.dart';
import '../widgets/ui_components.dart';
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
  String _selectedCategory = 'tous';

  static const List<Map<String, String>> _categories = [
    {'key': 'tous', 'label': 'Tous'},
    {'key': 'voirie', 'label': 'Voirie'},
    {'key': 'dechets', 'label': 'Déchets'},
    {'key': 'securite', 'label': 'Sécurité'},
    {'key': 'incendie', 'label': 'Incendie'},
    {'key': 'telecom', 'label': 'Télécom'},
    {'key': 'autre', 'label': 'Autre'},
  ];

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

  Widget _buildHeroHeader(
    BuildContext context, {
    required AuthSessionProvider auth,
    required int totalCount,
  }) {
    final greeting = auth.isAuthenticated && (auth.username?.isNotEmpty ?? false)
        ? 'Bonjour, ${auth.username}'
        : 'Bienvenue sur Signalement Urbain';
    final subtitle = auth.isAuthenticated
        ? 'Suivez les incidents signalés et contribuez à la ville de Ngaoundéré.'
        : 'Consultez librement les signalements ou connectez-vous pour agir.';

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$totalCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  totalCount > 1 ? 'incidents' : 'incident',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context, AuthSessionProvider auth, SignalementsProvider sigProv) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final cat = _categories[i];
              final selected = _selectedCategory == cat['key'];
              return ChoiceChip(
                label: Text(cat['label']!),
                selected: selected,
                onSelected: (_) {
                  setState(() => _selectedCategory = cat['key']!);
                  sigProv.applyFilters(type: cat['key']!, token: auth.token);
                },
                selectedColor: theme.colorScheme.primary,
                backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                side: BorderSide(
                  color: selected
                      ? theme.colorScheme.primary
                      : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : theme.colorScheme.onSurface,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 2),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<String>(
                value: sigProv.sortBy,
                isDense: true,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'recent', child: Text('Plus récents', style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(value: 'urgence', child: Text('Urgence', style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(value: 'reactions', child: Text('Plus soutenus', style: TextStyle(fontSize: 12))),
                  DropdownMenuItem(value: 'oldest', child: Text('Plus anciens', style: TextStyle(fontSize: 12))),
                ],
                onChanged: (val) {
                  if (val != null) sigProv.applyFilters(sort: val, token: auth.token);
                },
              ),
              if (auth.isAuthenticated)
                FilterChip(
                  label: const Text('Mes dossiers', style: TextStyle(fontSize: 12)),
                  selected: sigProv.mineOnly,
                  visualDensity: VisualDensity.compact,
                  onSelected: (v) => sigProv.applyFilters(mineOnly: v, token: auth.token),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthSessionProvider>();
    final sigProvider = context.watch<SignalementsProvider>();
    final allItems = sigProvider.items;

    if (sigProvider.isLoading && allItems.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: const [
              AppSkeletonCard(),
              AppSkeletonCard(),
              AppSkeletonCard(),
            ],
          ),
        ),
      );
    }

    if (allItems.isEmpty) {
      final hasErr = sigProvider.errorMessage != null;
      return EmptyStateView(
        icon: hasErr ? Icons.cloud_off_rounded : Icons.location_city_rounded,
        iconColor: hasErr ? AppColors.warning : theme.colorScheme.primary,
        title: hasErr ? 'Chargement impossible' : 'Aucun signalement',
        message: sigProvider.errorMessage ??
            'Aucun signalement urbain enregistré à Ngaoundéré pour le moment.',
        actionLabel: hasErr ? 'Réessayer' : 'Actualiser',
        onAction: () => sigProvider.fetchSignalements(token: auth.token),
      );
    }

    final items = _selectedCategory == 'tous'
        ? allItems
        : allItems
            .where((s) => s.type.toLowerCase() == _selectedCategory)
            .toList();

    final int totalDisplayedCount =
        sigProvider.total > 0 ? sigProvider.total : allItems.length;
    final int hasBanner = sigProvider.errorMessage != null ? 1 : 0;
    final int headerSlots = 2 + hasBanner; // Hero + Chips + optional error banner
    final int emptyFilterSlot = items.isEmpty ? 1 : 0;
    final int extraFooter =
        (items.isNotEmpty && (sigProvider.isLoadingMore || !sigProvider.hasMore)) ? 1 : 0;

    return RefreshIndicator(
      onRefresh: () => sigProvider.fetchSignalements(token: auth.token),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 92),
            itemCount: headerSlots + emptyFilterSlot + items.length + extraFooter,
            itemBuilder: (ctx, rawIndex) {
              if (rawIndex == 0) {
                return _buildHeroHeader(
                  context,
                  auth: auth,
                  totalCount: totalDisplayedCount,
                );
              }
              if (rawIndex == 1) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _buildCategoryChips(context, auth, sigProvider),
                );
              }
              if (hasBanner == 1 && rawIndex == 2) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sigProvider.errorMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.colorScheme.onSurface,
                          ),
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

              final i = rawIndex - headerSlots;
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: EmptyStateView(
                    icon: Icons.filter_list_off_rounded,
                    title: 'Aucun résultat',
                    message: 'Aucun signalement chargé ne correspond à cette catégorie.',
                    actionLabel: 'Voir tous',
                    onAction: () => setState(() => _selectedCategory = 'tous'),
                  ),
                );
              }

              if (i >= items.length) {
                if (sigProvider.isLoadingMore) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'Fin de la liste (${allItems.length} signalement(s))',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                );
              }

              final sig = items[i];
              final serviceColor = AppColors.serviceColor(sig.serviceCompetent);
              final bool isCreator = auth.isAuthenticated &&
                  auth.userId != null &&
                  auth.userId!.isNotEmpty &&
                  auth.userId == sig.userId;

              return AppSurfaceCard(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SignalementDetailScreen(signalementId: sig.id),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: serviceColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Center(
                            child: AppSvgIcons.service(sig.serviceCompetent, size: 22),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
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
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isCreator)
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.danger,
                                        size: 20,
                                      ),
                                      tooltip: 'Supprimer mon signalement',
                                      onPressed: () => _confirmDelete(context, sig.id),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sig.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    if (sig.allPhotos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: AppPhotoGallery(
                          photos: sig.allPhotos,
                          height: 165,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill(
                          label: SignalementLifecycle.label(
                            sig.statut,
                            isPendingOffline: sig.isPendingOffline,
                          ),
                          color: SignalementLifecycle.color(
                            sig.statut,
                            isPendingOffline: sig.isPendingOffline,
                          ),
                          icon: SignalementLifecycle.icon(
                            sig.statut,
                            isPendingOffline: sig.isPendingOffline,
                          ),
                        ),
                        A4UrgenceBadge(urgence: sig.urgence),
                        A5ServiceBadge(service: sig.serviceCompetent),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place_outlined,
                              size: 13,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${sig.latitude.toStringAsFixed(3)}, ${sig.longitude.toStringAsFixed(3)}',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
                                fontSize: 10.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 8),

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 22),
            SizedBox(width: 10),
            Text('Suppression', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          ],
        ),
        content: const Text(
          'Êtes-vous sûr de vouloir supprimer définitivement ce signalement ?\nCette action est réservée à son créateur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final auth = context.read<AuthSessionProvider>();
              final sigProvider = context.read<SignalementsProvider>();
              Navigator.pop(ctx);
              final success = await sigProvider.deleteSignalement(
                id: signalementId,
                token: auth.token ?? '',
              );
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Signalement supprimé avec succès.' : 'Échec de la suppression.'),
                    backgroundColor: success ? AppColors.success : AppColors.danger,
                  ),
                );
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}
