# 07 — AUDIT DE SÉCURITÉ LOCALE

1. **Hachage des mots de passe :** Utiliser un hachage **salé** (sel aléatoire 16 octets par utilisateur + itérations SHA-256/PBKDF2 via `crypto` ou `dart:convert` + `Random.secure()`), stocké dans `local_users(id, username, password_salt, password_hash)` dans SQLite. *Jamais en clair, jamais dans `SharedPreferences`.*
2. **Isolation des comptes & Actions sensibles :** Chaque signalement conserve `user_id` ; la suppression vérifie `signalement.userId == currentUserId`. `VisitorGuard` continue de bloquer `/create` et les réactions en mode visiteur.
3. **Protection des sessions :** Le jeton de session actif reste stocké exclusivement dans `flutter_secure_storage` (`AndroidOptions(encryptedSharedPreferences: true)`), purgé au `logout` et inscrit dans `local_revoked_tokens`.
4. **Sécurisation des fichiers médias :** Copier les images dans le répertoire privé interne de l'application (`ApplicationDocumentsDirectory`), avec contrôle d'extension et taille max (10 Mo).
5. **Limites intrinsèques d'une sécurité 100 % locale :**
   - Une authentification purement locale ne peut pas garantir une identité vérifiée par une autorité tierce.
   - Sur un appareil rooté ou via sauvegarde/extraction locale, les données SQLite restent sur le téléphone ; l'intégrité globale repose sur le sandboxing Android et Android Keystore.
