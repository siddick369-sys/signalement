// =============================================================
//  IMPLÉMENTATION FLUTTER WEB
//  Utilise les API HTML5 FileUploadInputElement & Capture Caméra
//  Compatible tous navigateurs (Chrome, Edge, Firefox, Safari, Mobile Web)
// =============================================================
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'photo_picker_models.dart';

class UniversalPhotoPicker {
  /// Ouvre l'explorateur de fichiers / la galerie pour sélectionner des images
  static Future<List<AppPhotoItem>> pickImages() async {
    final completer = Completer<List<AppPhotoItem>>();
    final html.FileUploadInputElement uploadInput = html.FileUploadInputElement()
      ..multiple = true
      ..accept = 'image/*';

    uploadInput.onChange.listen((e) async {
      final files = uploadInput.files;
      if (files == null || files.isEmpty) {
        completer.complete([]);
        return;
      }

      final List<AppPhotoItem> items = [];
      int readCount = 0;

      for (final file in files) {
        final reader = html.FileReader();
        reader.readAsArrayBuffer(file);
        reader.onLoadEnd.listen((e) {
          if (reader.result != null) {
            final Uint8List bytes = Uint8List.fromList(reader.result as List<int>);
            items.add(AppPhotoItem(name: file.name, bytes: bytes));
          }
          readCount++;
          if (readCount == files.length) {
            completer.complete(items);
          }
        });
        reader.onError.listen((err) {
          debugPrint('[Web Picker] Erreur lecture fichier: $err');
          readCount++;
          if (readCount == files.length) {
            completer.complete(items);
          }
        });
      }
    });

    // Déclenche l'ouverture de l'explorateur de fichiers / de la galerie
    uploadInput.click();

    // Timeout de sécurité si l'utilisateur annule le sélecteur
    return completer.future.timeout(
      const Duration(minutes: 5),
      onTimeout: () => [],
    );
  }

  /// Active la caméra pour filmer / prendre une photo
  /// Sur smartphone (Android/iOS) : capture="environment" lance directement l'application caméra
  /// Sur PC/Desktop : ouvre la boîte de dialogue photo ou webcam
  static Future<AppPhotoItem?> takePhoto() async {
    final completer = Completer<AppPhotoItem?>();
    final html.FileUploadInputElement cameraInput = html.FileUploadInputElement()
      ..multiple = false
      ..accept = 'image/*'
      ..setAttribute('capture', 'environment'); // Déclenche la caméra arrière

    cameraInput.onChange.listen((e) {
      final files = cameraInput.files;
      if (files == null || files.isEmpty) {
        completer.complete(null);
        return;
      }

      final file = files.first;
      final reader = html.FileReader();
      reader.readAsArrayBuffer(file);
      reader.onLoadEnd.listen((e) {
        if (reader.result != null) {
          final Uint8List bytes = Uint8List.fromList(reader.result as List<int>);
          completer.complete(AppPhotoItem(name: file.name, bytes: bytes));
        } else {
          completer.complete(null);
        }
      });
      reader.onError.listen((err) {
        debugPrint('[Web Camera] Erreur capture caméra: $err');
        completer.complete(null);
      });
    });

    cameraInput.click();

    return completer.future.timeout(
      const Duration(minutes: 5),
      onTimeout: () => null,
    );
  }

  /// Sélectionne une photo de profil sur le Web (parité avec photo_picker_io.dart)
  static Future<AppPhotoItem?> pickAvatar({bool fromCamera = false}) async {
    if (fromCamera) return takePhoto();
    final items = await pickImages();
    return items.isNotEmpty ? items.first : null;
  }
}
