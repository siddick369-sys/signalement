# Guide Code & Oral Complet — Moubeke (Étape 09 RSI 2 + Création B1, Caméra & GPS)

## 1. Périmètre Exact & Rôle
* **Microservice RSI 2 (Étape 09) :** Assemblage et expédition de la requête protégée de création (`POST /api/signalements`).
* **Module Socle Commun :** **Formulaire complet B1** (`B1CreateForm`), sélecteur **caméra/galerie multi-photos** (`UniversalPhotoPicker`), et **géolocalisation GPS réelle** (`geolocator`).

---

## 2. Discours Oral (50–60 secondes — Orienté Code)
> « Bonjour Monsieur le Professeur, je suis **Moubeke**.  
> Je suis responsable du parcours complet de **création de signalement (B1)** dans `b1_create_form.dart`.  
>  
> L'utilisateur renseigne la catégorie (`type`), le titre, la description et le niveau d'urgence **A4**. Pour les **photos**, j'ai intégré `UniversalPhotoPicker` (import conditionnel Web HTML5 vs Mobile `image_picker`) permettant la prise de photo par caméra ou la sélection multiple en galerie, avec téléversement multipart sur `/api/upload` et repli Base64. Pour le **GPS**, j'affiche un modal d'autorisation explicite avant d'appeler `Geolocator.getCurrentPosition()` avec repli gracieux sur Ngaoundéré (`7.32765, 13.58472`) en cas de refus. Enfin, `client.post('/api/signalements', body)` envoie le JSON authentifié ; en cas de véritable coupure réseau (`catch`), le signalement est confié à `B8OfflineQueue.enqueue()`. »

---

## 3. Carte Complète : Où Aller dans le Projet

| Ce que le prof veut voir | Fichier exact | Symbole / Lignes |
|---|---|---|
| Formulaire B1 complet | `mobile_app_flutter/lib/core_20_sur_20/b1_create_form.dart` | `_B1CreateFormState` (L.31-599), `_pickMultipleImages()` (L.65), `_takePhotoWithCamera()` (L.79), `_requestGpsWithModal()` (L.100-193), `_submit()` (L.196-306) |
| Sélecteur multi-plateforme (import conditionnel) | `mobile_app_flutter/lib/services/photo_picker/photo_picker.dart` | Export conditionnel `photo_picker_io.dart` vs `photo_picker_web.dart` |
| Caméra & Galerie Android/iOS | `mobile_app_flutter/lib/services/photo_picker/photo_picker_io.dart` | `pickImages()` (`pickMultiImage`), `takePhoto()` (`ImageSource.camera`) |
| Sélecteur Web | `mobile_app_flutter/lib/services/photo_picker/photo_picker_web.dart` | Input HTML5 `<input type="file" multiple>` |
| Permissions Android / iOS | `android/app/src/main/AndroidManifest.xml` & `ios/Runner/Info.plist` | `CAMERA`, `ACCESS_FINE_LOCATION`, `READ_MEDIA_IMAGES`, `NSLocationWhenInUseUsageDescription` |
| Widget démo RSI 2 | `mobile_app_flutter/lib/microservices_rsi2_client/Moubeke/protected_signalement_sender.dart` | `ProtectedSignalementSender` (L.11-149) |
| Backend démo payload | `backend_api/microservices_rsi2/09_Moubeke/protected_request_sender.py` | `prepare()` (L.10-37) |

---

## 4. Toutes les Questions Possibles du Jury & Réponses + Preuves Code

1. **« Comment votre sélecteur de photos fonctionne-t-il à la fois sur Android et sur Chrome Web sans crasher ? »**  
   *Réponse :* Montrer `lib/services/photo_picker/photo_picker.dart` : utilisation d'un **import conditionnel Dart** (`if (dart.library.html) 'photo_picker_web.dart'`), car `image_picker` sur Web ou `dart:html` sur Android causerait sinon des erreurs de compilation ou d'exécution.
2. **« Que se passe-t-il si le serveur renvoie une erreur 400 (titre vide) ou 401 (non connecté) dans B1 ? »**  
   *Réponse :* Montrer `_submit()` dans `b1_create_form.dart` L.283-286 : l'erreur HTTP est affichée telle quelle à l'utilisateur ; le signalement n'est **pas** mis en file hors-ligne B8 (seul le bloc `catch (e)` réseau déclenche B8, L.287-302).
3. **« Attention piège : Pourquoi voit-on `latitude: 48.8566` dans `protected_signalement_sender.dart` et `09_Moubeke/protected_request_sender.py` alors que l'app cible Ngaoundéré ? »**  
   *Réponse transparente :* Les fichiers dans `09_Moubeke/` étaient un gabarit pédagogique initial (avec coordonnées Paris par défaut), tandis que l'application réelle (`b1_create_form.dart` L.40-41, `signalement.dart` L.72-73, `b7_osm_map.dart` L.31, `main_server.py` L.503) utilise bien **Ngaoundéré, Cameroun (`7.32765, 13.58472`)** et les coordonnées GPS réelles du téléphone.
