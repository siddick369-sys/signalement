// =============================================================
//  IMPLÉMENTATION NATIVE ANDROID / IOS / DESKTOP (IO)
//  Utilise image_picker et les intents natifs Android (Caméra / Galerie)
// =============================================================
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'photo_picker_models.dart';

class UniversalPhotoPicker {
  static final ImagePicker _picker = ImagePicker();

  /// Ouvre la galerie Android ou l'explorateur de fichiers avec compression (max 1600px, q=80)
  static Future<List<AppPhotoItem>> pickImages() async {
    final List<AppPhotoItem> results = [];
    try {
      final List<XFile> files = await _picker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      for (final f in files) {
        final bytes = await f.readAsBytes();
        results.add(AppPhotoItem(name: f.name, bytes: bytes));
      }
    } catch (e) {
      debugPrint('[Native Picker] Erreur sélection multi-images : $e');
    }
    return results;
  }

  /// Active la caméra Android pour prendre une photo compressée (max 1600px, q=80)
  static Future<AppPhotoItem?> takePhoto() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        return AppPhotoItem(name: file.name, bytes: bytes);
      }
    } catch (e) {
      debugPrint('[Native Picker] Erreur capture caméra : $e');
    }
    return null;
  }

  /// Sélectionne ou capture une photo de profil légère (max 600px, q=82)
  static Future<AppPhotoItem?> pickAvatar({bool fromCamera = false}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: fromCamera ? CameraDevice.front : CameraDevice.rear,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 82,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        return AppPhotoItem(name: file.name, bytes: bytes);
      }
    } catch (e) {
      debugPrint('[Native Picker] Erreur sélection avatar : $e');
    }
    return null;
  }
}
