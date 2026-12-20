// =============================================================
//  B1 — Formulaire de création d'un signalement
//  Champs : type, titre, description, multi-upload photos (1 ou plusieurs), GPS en temps réel
//  Intègre le modal d'autorisation GPS, le sélecteur universel (Android & Web)
//  et l'ajout réactif instantané
//  100% SANS EMOJI — Icônes vectorielles SVG & Material
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/signalement.dart';
import '../providers/signalements_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_svg_icons.dart';
import '../widgets/ui_components.dart';
import '../services/photo_picker/photo_picker.dart';
import '../microservices_rsi2_client/Nguetche/auth_session_provider.dart';
import '../microservices_rsi2_client/Kratos/auth_interceptor.dart';
import 'b2_sqlite_db.dart';
import 'b8_offline_queue.dart';

class B1CreateForm extends StatefulWidget {
  const B1CreateForm({super.key});

  @override
  State<B1CreateForm> createState() => _B1CreateFormState();
}

class _B1CreateFormState extends State<B1CreateForm> {
  final _formKey = GlobalKey<FormState>();
  final _titreCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _manualUrlCtrl = TextEditingController();

  String _type = 'voirie';
  String _urgence = 'faible';
  // Coordonnées par défaut : Ngaoundéré, Cameroun (Centre-ville)
  double _lat = 7.32765;
  double _lng = 13.58472;
  String _positionStatus = 'Position par défaut : Ngaoundéré Centre';
  bool _isGettingGps = false;
  bool _isSubmitting = false;
  bool _isUploadingImages = false;
  String? _result;
  int? _responseCode;
  String? _pendingClientSideId;
  List<String> _uploadedPhotoUrls = [];
  int _uploadedPhotoCount = 0;

  // --- MULTI-PHOTOS (UNIVERSAL PICKER : ANDROID GALERIE & CAMÉRA + WEB EXPLORATEUR) ---
  final List<AppPhotoItem> _selectedPhotos = [];
  bool _showManualUrl = false;

  static const List<String> _types = ['voirie', 'securite', 'incendie', 'dechets', 'telecom', 'autre'];
  static const List<String> _urgences = ['faible', 'moyen', 'critique'];

  @override
  void dispose() {
    _titreCtrl.dispose();
    _descCtrl.dispose();
    _manualUrlCtrl.dispose();
    super.dispose();
  }

  /// SÉLECTION MULTIPLE D'IMAGES (GALERIE TÉLÉPHONE OU EXPLORATEUR DE FICHIERS)
  Future<void> _pickMultipleImages() async {
    try {
      final List<AppPhotoItem> picked = await UniversalPhotoPicker.pickImages();
      if (picked.isNotEmpty) {
        setState(() {
          _selectedPhotos.addAll(picked);
          _uploadedPhotoUrls = [];
          _uploadedPhotoCount = 0;
        });
      }
    } catch (e) {
      debugPrint('Erreur sélection multi-images : $e');
    }
  }

  /// PRISE DE PHOTO VIA LA CAMÉRA DU TÉLÉPHONE OU WEBCAM
  Future<void> _takePhotoWithCamera() async {
    try {
      final AppPhotoItem? photo = await UniversalPhotoPicker.takePhoto();
      if (photo != null) {
        setState(() {
          _selectedPhotos.add(photo);
          _uploadedPhotoUrls = [];
          _uploadedPhotoCount = 0;
        });
      }
    } catch (e) {
      debugPrint('Erreur prise photo caméra : $e');
    }
  }

  /// SUPPRESSION D'UNE IMAGE SÉLECTIONNÉE
  void _removeSelectedPhoto(int index) {
    setState(() {
      _selectedPhotos.removeAt(index);
      _uploadedPhotoUrls = [];
      _uploadedPhotoCount = 0;
    });
  }

  /// MODAL DE DEMANDE D'AUTORISATION GPS
  Future<void> _requestGpsWithModal() async {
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
                child: Text('Autorisation GPS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: const Text(
            'L\'application souhaite accéder à votre position géographique en temps réel pour géolocaliser précisément votre signalement urbain à Ngaoundéré.',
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
              child: const Text('Autoriser l\'accès'),
            ),
          ],
        );
      },
    );

    if (accepted != true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Accès GPS refusé. Position par défaut maintenue (Ngaoundéré).')),
        );
      }
      return;
    }

    // Récupération de la position en temps réel
    setState(() {
      _isGettingGps = true;
      _positionStatus = 'Acquisition des coordonnées GPS réelles en cours...';
    });

    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever || perm == LocationPermission.denied) {
        setState(() {
          _isGettingGps = false;
          _positionStatus = 'GPS non accordé par l\'OS. Ngaoundéré (7.32765, 13.58472)';
        });
        return;
      }

      final Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );

      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _isGettingGps = false;
        _positionStatus = 'Position GPS réelle acquise avec succès';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Position GPS en temps réel verrouillée')),
        );
      }
    } catch (_) {
      // Fallback gracieux sur Ngaoundéré
      setState(() {
        _lat = 7.32765;
        _lng = 13.58472;
        _isGettingGps = false;
        _positionStatus = 'Ngaoundéré Baladji (7.32765, 13.58472) - Fallback';
      });
    }
  }

  /// SOUMISSION AVEC TÉLÉVERSEMENT FIABLE, ANTI-DOUBLON ET REPRISE SANS ORPHELINS
  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSubmitting = true; _result = null; });

    final auth = context.read<AuthSessionProvider>();
    final client = AuthorizedHttpClient(token: auth.token);

    List<String> finalUploadedPhotoUrls = List<String>.from(_uploadedPhotoUrls);
    bool uploadNetworkFailure = false;

    // 1. TÉLÉVERSEMENT DES FICHIERS VERS /api/upload (réutilisation si déjà uploadés lors d'un retry)
    if (_selectedPhotos.isNotEmpty && _uploadedPhotoCount != _selectedPhotos.length) {
      setState(() => _isUploadingImages = true);
      try {
        final multipartFiles = <http.MultipartFile>[];
        for (int i = 0; i < _selectedPhotos.length; i++) {
          final photo = _selectedPhotos[i];
          multipartFiles.add(
            http.MultipartFile.fromBytes(
              'photos',
              photo.bytes,
              filename: photo.name.isNotEmpty ? photo.name : 'signalement_photo_$i.jpg',
            ),
          );
        }

        final streamed = await client.uploadMultipart('/api/upload', multipartFiles);
        final respStr = await streamed.stream.bytesToString();
        if (streamed.statusCode == 200) {
          final Map<String, dynamic> uploadJson = jsonDecode(respStr);
          final List<dynamic> urls = uploadJson['urls'] ?? [];
          finalUploadedPhotoUrls = urls.map((u) => u.toString()).toList();
          if (finalUploadedPhotoUrls.length != _selectedPhotos.length) {
            if (!mounted) return;
            setState(() {
              _isUploadingImages = false;
              _isSubmitting = false;
              _responseCode = 502;
              _result = 'Échec partiel du téléversement des photos. Veuillez réessayer.';
            });
            return;
          }
          _uploadedPhotoUrls = List<String>.from(finalUploadedPhotoUrls);
          _uploadedPhotoCount = _selectedPhotos.length;
        } else {
          String errMsg = 'Erreur téléversement (${streamed.statusCode})';
          try {
            final parsed = jsonDecode(respStr) as Map<String, dynamic>;
            if (parsed['error'] != null) errMsg = parsed['error'].toString();
          } catch (_) {}
          if (!mounted) return;
          setState(() {
            _isUploadingImages = false;
            _isSubmitting = false;
            _responseCode = streamed.statusCode;
            _result = 'Impossible d\'envoyer la photo : $errMsg';
          });
          return;
        }
      } catch (e) {
        debugPrint('Erreur réseau téléversement multipart : $e');
        uploadNetworkFailure = true;
      }

      if (mounted) setState(() => _isUploadingImages = false);
    }

    // Fallback offline uniquement en cas d'indisponibilité réseau (jamais sur HTTP 4xx/5xx)
    if (uploadNetworkFailure && finalUploadedPhotoUrls.isEmpty) {
      for (final photo in _selectedPhotos) {
        finalUploadedPhotoUrls.add('data:image/jpeg;base64,${base64Encode(photo.bytes)}');
      }
    }

    // Ajout éventuel de l'URL manuelle saisie
    final manualUrl = _manualUrlCtrl.text.trim();
    if (manualUrl.isNotEmpty && !finalUploadedPhotoUrls.contains(manualUrl)) {
      finalUploadedPhotoUrls.insert(0, manualUrl);
    }

    // 2. ENVOI DU SIGNALEMENT COMPLET (idempotent via _pendingClientSideId)
    final clientSideId = _pendingClientSideId ??= 'sig-${DateTime.now().microsecondsSinceEpoch}';
    final body = {
      'id': clientSideId,
      'type': _type,
      'titre': _titreCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'photo_url': finalUploadedPhotoUrls.isNotEmpty ? finalUploadedPhotoUrls.first : '',
      'photos': finalUploadedPhotoUrls,
      'latitude': _lat,
      'longitude': _lng,
      'urgence': _urgence,
    };

    try {
      if (uploadNetworkFailure) {
        throw Exception('Serveur injoignable lors de l\'envoi des photos');
      }
      final response = await client.post('/api/signalements', body);
      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _responseCode = response.statusCode;
        if (response.statusCode == 201 || response.statusCode == 200) {
          _result = 'Signalement créé avec succès ! (${finalUploadedPhotoUrls.length} photo(s) attachée(s))';

          if (data['signalement'] != null) {
            final created = Signalement.fromJson(data['signalement'] as Map<String, dynamic>);
            context.read<SignalementsProvider>().addCreatedSignalement(created);
            final cached = created.toJson();
            cached['is_synced'] = 1;
            B2SqliteDb.insert(cached);
          }
          // Réinitialisation propre pour éviter les doublons
          _titreCtrl.clear();
          _descCtrl.clear();
          _manualUrlCtrl.clear();
          _selectedPhotos.clear();
          _uploadedPhotoUrls = [];
          _uploadedPhotoCount = 0;
          _pendingClientSideId = null;
        } else {
          // Erreur HTTP 400, 401, 403, 500 -> Ne PAS mettre en file hors-ligne
          _result = 'Erreur ${response.statusCode} : ${data['error'] ?? 'Requête refusée'}';
        }
      });
    } catch (e) {
      // Véritable erreur réseau / serveur injoignable -> File d'attente hors-ligne B8
      final offlineRecord = Map<String, dynamic>.from(body);
      offlineRecord['user_id'] = auth.userId ?? '';
      offlineRecord['date_creation'] = DateTime.now().toUtc().toIso8601String();
      offlineRecord['statut'] = 'en_attente';
      await B8OfflineQueue.enqueue(offlineRecord);

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _responseCode = 0;
        _pendingClientSideId = null;
        _uploadedPhotoUrls = [];
        _uploadedPhotoCount = 0;
        _result =
            'Mode hors-ligne (B8) : serveur injoignable. Signalement sauvegardé dans la file d\'attente SQLite locale et prêt pour synchronisation.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSuccess = _responseCode == 201 || _responseCode == 200;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau signalement'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Section 1 : Informations principales
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionHeader(
                          title: 'Informations du signalement',
                          subtitle: 'Décrivez clairement le problème constaté.',
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        DropdownButtonFormField<String>(
                          initialValue: _type,
                          decoration: const InputDecoration(
                            labelText: 'Catégorie',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: _types
                              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                              .toList(),
                          onChanged: (v) => setState(() => _type = v!),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _titreCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Titre *',
                            hintText: 'Ex. Nid-de-poule avenue principale',
                            prefixIcon: Icon(Icons.title_rounded),
                          ),
                          validator: (v) => v == null || v.isEmpty ? 'Titre obligatoire' : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _descCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description détaillée *',
                            hintText: 'Précisez les repères et l\'ampleur du problème...',
                            alignLabelWithHint: true,
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Description obligatoire' : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        DropdownButtonFormField<String>(
                          initialValue: _urgence,
                          decoration: const InputDecoration(
                            labelText: 'Niveau d\'urgence',
                            prefixIcon: Icon(Icons.priority_high_rounded),
                          ),
                          items: _urgences
                              .map((u) => DropdownMenuItem(value: u, child: Text(u.toUpperCase())))
                              .toList(),
                          onChanged: (v) => setState(() => _urgence = v!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Section 2 : Photos
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Photos',
                          subtitle: 'Ajoutez une ou plusieurs photos pour appuyer le signalement.',
                          trailing: _selectedPhotos.isNotEmpty
                              ? StatusPill(
                                  label: '${_selectedPhotos.length} sélectionnée(s)',
                                  color: theme.colorScheme.primary,
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _pickMultipleImages,
                                icon: const Icon(Icons.photo_library_outlined, size: 18),
                                label: const Text('Galerie'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _takePhotoWithCamera,
                                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                                label: const Text('Caméra'),
                              ),
                            ),
                          ],
                        ),
                        if (_selectedPhotos.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            height: 92,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _selectedPhotos.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(AppRadius.md),
                                      child: Image.memory(
                                        _selectedPhotos[index].bytes,
                                        width: 92,
                                        height: 92,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: () => _removeSelectedPhoto(index),
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: AppColors.danger,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close, size: 13, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        InkWell(
                          onTap: () => setState(() => _showManualUrl = !_showManualUrl),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showManualUrl ? Icons.expand_less : Icons.expand_more,
                                  size: 18,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _showManualUrl
                                      ? 'Masquer le champ URL'
                                      : 'Ou ajouter une URL d\'image directe',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showManualUrl) ...[
                          const SizedBox(height: AppSpacing.sm),
                          TextFormField(
                            controller: _manualUrlCtrl,
                            decoration: const InputDecoration(
                              labelText: 'URL de l\'image (https://...)',
                              isDense: true,
                              prefixIcon: Icon(Icons.link_rounded),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Section 3 : Position GPS
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(
                          title: 'Localisation GPS',
                          subtitle: 'Ngaoundéré — position attachée au signalement.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.my_location_rounded, color: theme.colorScheme.primary, size: 20),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Lat ${_lat.toStringAsFixed(5)}  •  Lng ${_lng.toStringAsFixed(5)}',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _positionStatus,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: _isGettingGps ? null : _requestGpsWithModal,
                          icon: _isGettingGps
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.gps_fixed_rounded, size: 18),
                          label: const Text('Actualiser ma position GPS'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (_result != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: (isSuccess ? AppColors.success : AppColors.danger)
                            .withValues(alpha: 0.1),
                        border: Border.all(
                          color: (isSuccess ? AppColors.success : AppColors.danger)
                              .withValues(alpha: 0.4),
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSuccess ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
                            color: isSuccess ? AppColors.success : AppColors.danger,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _result!,
                              style: TextStyle(
                                color: isSuccess ? AppColors.success : AppColors.danger,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  SizedBox(
                    height: 50,
                    child: _isSubmitting || _isUploadingImages
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _isUploadingImages
                                    ? 'Téléversement des photos en cours...'
                                    : 'Enregistrement du signalement...',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          )
                        : ElevatedButton.icon(
                            onPressed: _submit,
                            icon: AppSvgIcons.check(color: Colors.white, size: 18),
                            label: const Text('Enregistrer le signalement', style: TextStyle(fontSize: 15)),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
