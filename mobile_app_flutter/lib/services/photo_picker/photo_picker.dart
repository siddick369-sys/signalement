// =============================================================
//  SÉLECTEUR DE PHOTOS UNIVERSEL (EXPORT CONDITIONNEL)
//  Bascule automatiquement entre l'implémentation Android Native (IO)
//  et l'implémentation Web HTML5 sans aucun conflit de compilation
// =============================================================
export 'photo_picker_models.dart';
export 'photo_picker_io.dart'
    if (dart.library.html) 'photo_picker_web.dart';
