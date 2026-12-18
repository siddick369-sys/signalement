// =============================================================
//  MODÈLES POUR LE SÉLECTEUR DE PHOTOS UNIVERSEL (ANDROID & WEB)
// =============================================================
import 'dart:typed_data';

class AppPhotoItem {
  final String name;
  final Uint8List bytes;

  const AppPhotoItem({
    required this.name,
    required this.bytes,
  });
}
