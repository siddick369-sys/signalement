// =============================================================
//  GALERIE MULTI-PHOTOS ASYNCHRONE — B6 & MULTI-UPLOAD
//  Affiche une ou plusieurs photos dans la carte de signalement
//  Supporte les URLs distantes (HTTP/HTTPS) et Base64 locales
//  100% SANS EMOJI — Icônes Vectorielles SVG & Material
// =============================================================
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/secure_http/secure_http.dart';
import 'app_svg_icons.dart';

class AppPhotoGallery extends StatelessWidget {
  final List<String> photos;
  final double height;

  const AppPhotoGallery({
    super.key,
    required this.photos,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();

    // 1 seule photo : Affichage large avec coins arrondis
    if (photos.length == 1) {
      return Padding(
        padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: GestureDetector(
            onTap: () => _showFullScreenImage(context, photos.first),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: _buildSingleImage(photos.first, fit: BoxFit.cover),
            ),
          ),
        ),
      );
    }

    // Plusieurs photos : Galerie horizontale défilante avec badge du nombre de photos
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.photo_library_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                '${photos.length} photos attachées',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              const Spacer(),
              Text(
                'Faites glisser pour voir toutes les photos',
                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final photo = photos[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GestureDetector(
                    onTap: () => _showFullScreenImage(context, photo, photoIndex: index + 1, totalPhotos: photos.length),
                    child: Stack(
                      children: [
                        SizedBox(
                          width: height * 1.3,
                          height: height,
                          child: _buildSingleImage(photo, fit: BoxFit.cover),
                        ),
                        // Badge d'index photo (ex: 1/3)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${index + 1}/${photos.length}',
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Construit une image soit depuis une URL réseau soit depuis Base64 (B6 Asynchrone)
  Widget _buildSingleImage(String source, {BoxFit fit = BoxFit.cover}) {
    if (source.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: Center(child: AppSvgIcons.warning(color: Colors.grey, size: 28)),
      );
    }

    // Cas 1 : Données encodées en Base64
    if (source.startsWith('data:image')) {
      try {
        final commaIdx = source.indexOf(',');
        final base64Str = commaIdx != -1 ? source.substring(commaIdx + 1) : source;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, __, ___) => _errorPlaceholder(),
        );
      } catch (_) {
        return _errorPlaceholder();
      }
    }

    // Cas 2 : URL interne backend HTTPS (chargée via SecureHttp avec vérification CA locale)
    if (source.startsWith(ApiConfig.baseUrl)) {
      return FutureBuilder<Uint8List?>(
        future: SecureHttp.client
            .get(Uri.parse(source))
            .timeout(const Duration(seconds: 8))
            .then((r) => r.statusCode == 200 ? r.bodyBytes : null)
            .catchError((_) => null),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              color: Colors.grey[100],
              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return Image.memory(
              snapshot.data!,
              fit: fit,
              errorBuilder: (_, __, ___) => _errorPlaceholder(),
            );
          }
          return _errorPlaceholder();
        },
      );
    }

    // Cas 3 : URL Réseau publique (HTTPS) avec chargement asynchrone non-bloquant (B6)
    return Image.network(
      source,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: Colors.grey[100],
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: progress.expectedTotalBytes != null
                  ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _errorPlaceholder(),
    );
  }

  Widget _errorPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppSvgIcons.warning(color: Colors.grey, size: 24),
          const SizedBox(height: 4),
          Text('Image indisponible', style: TextStyle(color: Colors.grey[600], fontSize: 10)),
        ],
      ),
    );
  }

  /// Boîte de dialogue plein écran pour zoomer sur la photo
  void _showFullScreenImage(BuildContext context, String source, {int? photoIndex, int? totalPhotos}) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildSingleImage(source, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            if (photoIndex != null && totalPhotos != null)
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Photo $photoIndex / $totalPhotos',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
