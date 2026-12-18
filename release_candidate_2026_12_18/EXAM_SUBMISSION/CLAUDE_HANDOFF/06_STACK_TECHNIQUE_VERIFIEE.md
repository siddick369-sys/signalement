# 06 — STACK TECHNIQUE VÉRIFIÉE (PREUVES & VERSIONS)

Toutes les versions ci-dessous ont été vérifiées directement sur les binaires et fichiers de verrouillage du projet :

| Catégorie | Technologie / Outil | Version exacte | Source de preuve |
|---|---|---|---|
| **Langage Backend** | Python | `3.11.8` | `python --version` |
| **Framework Backend** | Flask | `3.1.3` | `importlib.metadata.version('flask')` |
| **CORS Backend** | Flask-CORS | `6.0.5` | `importlib.metadata.version('flask-cors')` |
| **Serveur WSGI/TLS** | Werkzeug | `3.1.9` | `importlib.metadata.version('werkzeug')` |
| **Jetons JWT** | PyJWT | `2.13.0` | `importlib.metadata.version('pyjwt')` |
| **Cryptographie TLS** | cryptography | `50.0.0` | `importlib.metadata.version('cryptography')` |
| **BDD Serveur** | SQLite (`sqlite3`) | `3.43.1` | `sqlite3.sqlite_version` |
| **Framework Mobile/Web** | Flutter (`stable`) | `3.44.6` | `flutter --version` |
| **Langage Mobile/Web** | Dart | `3.12.2` | `flutter --version` |
| **Client HTTP** | `http` | `1.6.0` | `pubspec.lock` |
| **BDD Mobile** | `sqflite` / `path` | `2.4.5` / `1.9.1` | `pubspec.lock` |
| **Stockage Sécurisé** | `flutter_secure_storage` | `9.2.4` | `pubspec.lock` |
| **État Réactif** | `provider` | `6.1.5+1` | `pubspec.lock` |
| **Cartographie** | `flutter_map` / `latlong2` | `6.2.1` / `0.9.1` | `pubspec.lock` |
| **Géolocalisation** | `geolocator` | `11.1.0` | `pubspec.lock` |
| **Médias** | `image_picker` | `1.2.4` | `pubspec.lock` |
| **Icônes Vectorielles** | `flutter_svg` | `2.3.2` | `pubspec.lock` |
| **JDK / Gradle** | OpenJDK Temurin / Gradle | `21.0.13.1 LTS` / `9.1.0` | `java -version` / `gradle-wrapper.properties` |
| **APK Cible** | Android SDK | `minSdk 24` / `targetSdk 36` | `aapt2 dump badging Signalement_Urbain_Final.apk` |
| **Génération PDF** | ReportLab | `4.5.1` | `importlib.metadata.version('reportlab')` |
