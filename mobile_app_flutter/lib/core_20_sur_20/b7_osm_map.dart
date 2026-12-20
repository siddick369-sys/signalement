// =============================================================
//  B7 — Carte Interactive OpenStreetMap (flutter_map) — Ngaoundéré (Cameroun)
//  Synchronisée en temps réel avec SignalementsProvider (apparition instantanée)
//  Positionnement exact selon les coordonnées GPS réelles de l'utilisateur
//  Mise en avant distinctive des signalements créés par l'utilisateur connecté
//  100% SANS EMOJI — Icônes vectorielles SVG & Material
// =============================================================
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../models/signalement.dart';
import '../providers/signalements_provider.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../widgets/app_svg_icons.dart';
import '../widgets/app_photo_gallery.dart';

class OsmMapPage extends StatefulWidget {
  const OsmMapPage({super.key});

  @override
  State<OsmMapPage> createState() => _OsmMapPageState();
}

class _OsmMapPageState extends State<OsmMapPage> {
  final MapController _mapController = MapController();

  // Coordonnées géographiques de référence : Ngaoundéré, Cameroun (Centre-ville)
  static const LatLng _centreNgaoundere = LatLng(7.32765, 13.58472);

  LatLng _currentCenter = _centreNgaoundere;
  LatLng? _userRealTimePosition;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<SignalementsProvider>();
      if (prov.items.isEmpty) {
        prov.fetchSignalements();
      }
    });
  }

  /// MODAL DE DEMANDE D'AUTORISATION GPS
  Future<void> _requestGpsPermissionAndCenter() async {
    final bool? accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              AppSvgIcons.gps(color: const Color(0xFF1976D2), size: 24),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Localisation GPS en temps réel', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: const Text(
            'L\'application a besoin d\'accéder à votre position GPS en temps réel pour centrer la carte sur votre position exacte à Ngaoundéré.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Refuser', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
              ),
              child: const Text('Autoriser l\'accès GPS'),
            ),
          ],
        );
      },
    );

    if (accepted != true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Accès GPS refusé. Carte maintenue sur Ngaoundéré Centre.')),
        );
      }
      return;
    }

    setState(() => _isLocating = true);

    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever || perm == LocationPermission.denied) {
        setState(() => _isLocating = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Autorisation refusée au niveau du système d\'exploitation.')),
          );
        }
        return;
      }

      final Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );

      final userPos = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _userRealTimePosition = userPos;
        _currentCenter = userPos;
      });

      _mapController.move(userPos, 15.0);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Position temps réel verrouillée : ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      // Repli gracieux : recentrer sur Ngaoundéré
      setState(() {
        _isLocating = false;
        _userRealTimePosition = _centreNgaoundere;
        _currentCenter = _centreNgaoundere;
      });
      _mapController.move(_centreNgaoundere, 14.5);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Position verrouillée : Ngaoundéré (7.32765, 13.58472)')),
      );
    }
  }

  bool _hasValidCoords(Signalement sig) {
    final lat = sig.latitude;
    final lng = sig.longitude;
    if (!lat.isFinite || !lng.isFinite) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    if (lat == 0 && lng == 0) return false;
    return true;
  }

  Color _getColorForUrgence(String urgence) {
    switch (urgence.toLowerCase()) {
      case 'critique':
        return const Color(0xFFD32F2F); // Rouge
      case 'moyen':
        return const Color(0xFFF57C00); // Orange
      case 'faible':
      default:
        return const Color(0xFF1976D2); // Bleu
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigProvider = context.watch<SignalementsProvider>();
    final auth = context.watch<AuthSessionProvider>();

    final theme = Theme.of(context);
    final signalements = sigProvider.items.where(_hasValidCoords).toList();
    final currentUserId = auth.userId;

    // Déterminer s'il existe au moins un signalement créé par le créateur connecté
    Signalement? monDernierSignalement;
    if (auth.isAuthenticated && currentUserId != null) {
      try {
        monDernierSignalement = signalements.firstWhere((s) => s.userId == currentUserId);
      } catch (_) {
        monDernierSignalement = null;
      }
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _currentCenter,
            initialZoom: 13.5,
          ),
          children: [
            // Tuiles OpenStreetMap
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.rsi2.signalement.ngaoundere',
            ),

            // Couche de marqueurs synchronisée en TEMPS RÉEL avec les signalements
            MarkerLayer(
              markers: [
                // 1. Marqueurs des signalements (avec mise en valeur spéciale pour le créateur)
                ...signalements.map((sig) {
                  final pos = LatLng(sig.latitude, sig.longitude);
                  final col = _getColorForUrgence(sig.urgence);
                  final isMySignalement = auth.isAuthenticated && sig.userId == currentUserId;

                  return Marker(
                    point: pos,
                    width: isMySignalement ? 54 : 44,
                    height: isMySignalement ? 54 : 44,
                    child: GestureDetector(
                      onTap: () => _showSignalementDetails(sig, isMySignalement),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Halo / anneau pour le créateur
                          if (isMySignalement)
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.amber.withValues(alpha: 0.35),
                                border: Border.all(color: Colors.amber[800]!, width: 2.5),
                              ),
                            ),
                          // Pin principal
                          Container(
                            width: 38,
                            height: 38,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: col.withValues(alpha: 0.5),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: AppSvgIcons.location(color: col, size: 24),
                          ),
                          // Badge étoile "Créateur"
                          if (isMySignalement)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.amber,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.star, size: 10, color: Colors.black),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),

                // 2. Marqueur de la position de l'utilisateur en temps réel
                if (_userRealTimePosition != null)
                  Marker(
                    point: _userRealTimePosition!,
                    width: 42,
                    height: 42,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1976D2).withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFF1976D2),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: AppSvgIcons.gps(color: Colors.white, size: 10),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // Mention d'attribution légale OpenStreetMap (B7)
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors — Ngaoundéré, Cameroun'),
              ],
            ),
          ],
        ),

        // Bannière informative Ngaoundéré en haut
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.5)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                ),
                child: Row(
                  children: [
                    AppSvgIcons.location(color: theme.colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ngaoundéré, Adamaoua (${signalements.length} signalements affichés)',
                        style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Actualiser les signalements',
                      icon: sigProvider.isLoading
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.refresh, size: 20),
                      onPressed: sigProvider.isLoading
                          ? null
                          : () => sigProvider.fetchSignalements(token: auth.token),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
              ),
              if (sigProvider.errorMessage != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    sigProvider.errorMessage!,
                    style: TextStyle(fontSize: 11, color: theme.colorScheme.error),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],

              // Si le créateur a un signalement, bouton raccourci pour se centrer dessus
              if (monDernierSignalement != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(Icons.star, size: 14, color: Colors.amber),
                    backgroundColor: Colors.white.withValues(alpha: 0.95),
                    label: Text(
                      'Mon signalement : ${monDernierSignalement.titre}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () {
                      final target = LatLng(monDernierSignalement!.latitude, monDernierSignalement.longitude);
                      _mapController.move(target, 16.0);
                      _showSignalementDetails(monDernierSignalement, true);
                    },
                  ),
                ),
              ],
            ],
          ),
        ),

        // Bouton flottant « Ma position GPS » avec déclenchement du modal
        Positioned(
          right: 16,
          bottom: 24,
          child: FloatingActionButton.extended(
            heroTag: 'ngaoundere_gps_btn',
            backgroundColor: const Color(0xFF1976D2),
            foregroundColor: Colors.white,
            icon: _isLocating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : AppSvgIcons.gps(color: Colors.white, size: 18),
            label: const Text('Ma Position (GPS Temps Réel)'),
            onPressed: _isLocating ? null : _requestGpsPermissionAndCenter,
          ),
        ),
      ],
    );
  }

  /// Boîte de dialogue détaillée du signalement sélectionné sur la carte
  void _showSignalementDetails(Signalement sig, bool isMySignalement) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête : Service compétent & Titre
            Row(
              children: [
                AppSvgIcons.service(sig.serviceCompetent, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sig.titre,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Badge distinctif "Créé par vous"
            if (isMySignalement)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber[800]!),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, size: 14, color: Colors.amber[900]),
                    const SizedBox(width: 6),
                    Text(
                      'Créé par vous en temps réel (Créateur)',
                      style: TextStyle(color: Colors.amber[900], fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),

            // Description
            Text(
              sig.description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),

            // Photos attachées (si présentes)
            if (sig.allPhotos.isNotEmpty) ...[
              AppPhotoGallery(photos: sig.allPhotos, height: 120),
              const SizedBox(height: 8),
            ],

            // Détails techniques (A4, A5, GPS)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getColorForUrgence(sig.urgence).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: _getColorForUrgence(sig.urgence)),
                  ),
                  child: Text(
                    'Urgence : ${sig.urgence.toUpperCase()}',
                    style: TextStyle(color: _getColorForUrgence(sig.urgence), fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey[50],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blueGrey),
                  ),
                  child: Text(
                    sig.serviceCompetent,
                    style: TextStyle(color: Colors.blueGrey[800], fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Coordonnées GPS exactes à Ngaoundéré
            Row(
              children: [
                AppSvgIcons.gps(color: Colors.grey, size: 16),
                const SizedBox(width: 6),
                Text(
                  'GPS : ${sig.latitude.toStringAsFixed(5)}, ${sig.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Colors.grey),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _mapController.move(LatLng(sig.latitude, sig.longitude), 16.0);
                  },
                  icon: const Icon(Icons.center_focus_strong, size: 16),
                  label: const Text('Centrer', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
