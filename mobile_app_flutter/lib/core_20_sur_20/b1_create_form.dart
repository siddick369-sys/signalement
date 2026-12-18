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
import '../widgets/app_svg_icons.dart';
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

  /// SOUMISSION AVEC TÉLÉVERSEMENT DES IMAGES ET ENREGISTREMENT
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSubmitting = true; _result = null; });

    final auth = context.read<AuthSessionProvider>();
    final client = AuthorizedHttpClient(token: auth.token);

    List<String> finalUploadedPhotoUrls = [];

    // 1. TÉLÉVERSEMENT DES FICHIERS VERS LE BACKEND (/api/upload) AUTHENTIFIÉ
    if (_selectedPhotos.isNotEmpty) {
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
        }
      } catch (e) {
        debugPrint('Erreur téléversement multipart : $e');
      }

      // Fallback Base64 si le téléversement multipart n'a pas répondu (ex: mode hors-ligne)
      if (finalUploadedPhotoUrls.isEmpty) {
        for (final photo in _selectedPhotos) {
          finalUploadedPhotoUrls.add('data:image/jpeg;base64,${base64Encode(photo.bytes)}');
        }
      }
      if (mounted) setState(() => _isUploadingImages = false);
    }

    // Ajout éventuel de l'URL manuelle saisie
    final manualUrl = _manualUrlCtrl.text.trim();
    if (manualUrl.isNotEmpty && !finalUploadedPhotoUrls.contains(manualUrl)) {
      finalUploadedPhotoUrls.insert(0, manualUrl);
    }

    // 2. ENVOI DU SIGNALEMENT COMPLET (B1 + B5 JSON)
    final clientSideId = 'sig-${DateTime.now().microsecondsSinceEpoch}';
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

          // APPARITION EN TEMPS RÉEL : Ajout instantané dans la liste partagée + cache SQLite
          if (data['signalement'] != null) {
            final created = Signalement.fromJson(data['signalement'] as Map<String, dynamic>);
            context.read<SignalementsProvider>().addCreatedSignalement(created);
            final cached = created.toJson();
            cached['is_synced'] = 1;
            B2SqliteDb.insert(cached);
          }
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
        _result =
            'Mode hors-ligne (B8) : serveur injoignable. Signalement sauvegardé dans la file d\'attente SQLite locale et prêt pour synchronisation.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un signalement'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Type de signalement
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type de signalement', border: OutlineInputBorder()),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),

              // Titre
              TextFormField(
                controller: _titreCtrl,
                decoration: const InputDecoration(labelText: 'Titre *', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Titre obligatoire' : null,
              ),
              const SizedBox(height: 12),

              // Description
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description détaillée *', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Description obligatoire' : null,
              ),
              const SizedBox(height: 12),

              // Urgence (A4)
              DropdownButtonFormField<String>(
                value: _urgence,
                decoration: const InputDecoration(labelText: 'Niveau d\'urgence (A4)', border: OutlineInputBorder()),
                items: _urgences.map((u) => DropdownMenuItem(value: u, child: Text(u.toUpperCase()))).toList(),
                onChanged: (v) => setState(() => _urgence = v!),
              ),
              const SizedBox(height: 14),

              // --- CHAMP PHOTO : MULTI-UPLOAD (GALERIE TÉLÉPHONE & CAMÉRA) ---
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.add_a_photo_outlined, color: Color(0xFF1976D2), size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'Photos du signalement (Une ou plusieurs)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const Spacer(),
                          if (_selectedPhotos.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue[100],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_selectedPhotos.length} sélectionnée(s)',
                                style: TextStyle(color: Colors.blue[900], fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Prenez une photo en direct ou choisissez des images depuis la galerie / vos fichiers.',
                        style: TextStyle(color: Colors.grey[700], fontSize: 11),
                      ),
                      const SizedBox(height: 12),

                      // Boutons d'action pour le sélecteur
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _pickMultipleImages,
                              icon: const Icon(Icons.photo_library, size: 18),
                              label: const Text('Galerie / Fichiers'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1976D2),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _takePhotoWithCamera,
                              icon: const Icon(Icons.camera_alt, size: 18),
                              label: const Text('Prendre photo'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Aperçu des miniatures sélectionnées
                      if (_selectedPhotos.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 90,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _selectedPhotos.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              return Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.memory(
                                      _selectedPhotos[index].bytes,
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  // Bouton de suppression de la miniature
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: GestureDetector(
                                      onTap: () => _removeSelectedPhoto(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close, size: 14, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),
                      // Option alternative : saisie d'une URL manuelle
                      InkWell(
                        onTap: () => setState(() => _showManualUrl = !_showManualUrl),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showManualUrl ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                              size: 18,
                              color: Colors.grey[600],
                            ),
                            Text(
                              _showManualUrl ? 'Masquer URL manuelle' : 'Ou ajouter une URL d\'image directe...',
                              style: TextStyle(color: Colors.grey[700], fontSize: 11, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                      if (_showManualUrl) ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _manualUrlCtrl,
                          decoration: const InputDecoration(
                            labelText: 'URL Photo distante (https://...)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Position GPS en temps réel & Modal d'autorisation
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppSvgIcons.location(color: const Color(0xFF1976D2), size: 20),
                          const SizedBox(width: 8),
                          const Text('Coordonnées Géographiques (Ngaoundéré)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Latitude : ${_lat.toStringAsFixed(5)}  |  Longitude : ${_lng.toStringAsFixed(5)}',
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(_positionStatus, style: TextStyle(color: Colors.grey[700], fontSize: 11)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _isGettingGps ? null : _requestGpsWithModal,
                        icon: _isGettingGps
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : AppSvgIcons.gps(color: const Color(0xFF1976D2), size: 16),
                        label: const Text('Actualiser ma position GPS en temps réel (Modal)'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (_result != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _responseCode == 201 ? Colors.green[50] : Colors.red[50],
                    border: Border.all(color: _responseCode == 201 ? Colors.green : Colors.red),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _responseCode == 201
                          ? AppSvgIcons.check(color: Colors.green, size: 20)
                          : AppSvgIcons.warning(color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _result!,
                          style: TextStyle(
                            color: _responseCode == 201 ? Colors.green[800] : Colors.red[800],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: _isSubmitting || _isUploadingImages
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 12),
                          Text(
                            _isUploadingImages ? 'Téléversement des photos en cours...' : 'Enregistrement du signalement...',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      )
                    : ElevatedButton.icon(
                        onPressed: _submit,
                        icon: AppSvgIcons.check(color: Colors.white, size: 18),
                        label: const Text('Enregistrer le signalement', style: TextStyle(fontSize: 15)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}
