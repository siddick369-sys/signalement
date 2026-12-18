# 03 — CONCEPTION SUPABASE STORAGE PRIVÉ POUR LES PHOTOS (PHASE 3)

---

## 1. Décision architecturale : Bucket PRIVÉ par défaut (`signalements-photos`)

Conformément à la décision de sécurité du projet :
- Le bucket Supabase Storage **`signalements-photos`** est configuré en **mode PRIVÉ (`public = false`)**.
- Aucune requête anonyme directe vers `https://<ref>.supabase.co/storage/v1/object/public/...` n'est autorisée.
- Aucune clé privilégiée (`SUPABASE_SERVICE_ROLE_KEY`) n'est embarquée dans l'APK Flutter.

---

## 2. Flux sécurisé d'upload, d'affichage et de suppression (`backend_api/storage_service.py`)

1. **Upload authentifié (`POST /api/upload`, protégé par `@require_auth`) :**
   - Validation stricte de l'extension (`.jpg`, `.jpeg`, `.png`, `.webp`, `.gif`), du type MIME et de la taille maximale (`10 Mo`).
   - Génération d'un identifiant unique `<uuid4().hex><ext>` sans traversée de chemin (`os.path.basename`).
   - Envoi serveur-à-serveur par Flask vers `POST /storage/v1/object/signalements-photos/<fichier>` avec `SUPABASE_SERVICE_ROLE_KEY`.
   - Retour de l'URL pérenne du backend : `https://<backend>/api/media/<fichier>`.
2. **Affichage sécurisé dans Flutter (`GET /api/media/<fichier>`):**
   - **Mode streaming sécurisé (défaut) :** Flask télécharge l'image depuis le bucket privé (`/storage/v1/object/authenticated/...` via `SUPABASE_SERVICE_ROLE_KEY`) et la sert en HTTPS sans exposer de clé secrète au client, tout en restant compatible avec le cache SQLite/Flutter (`B6`) et sans expiration de lien en base.
   - **Mode URL signée (`GET /api/media/<fichier>?signed=1`, protégé par `@require_auth`) :** génère une URL signée temporaire (`expiresIn: 3600`) via `/storage/v1/object/sign/...`.
3. **Suppression cohérente (`DELETE /api/signalements/<sid>`) :**
   - Seul le créateur du signalement peut supprimer l'enregistrement (`403` sinon).
   - Le backend extrait automatiquement les noms de fichiers médias associés (`/api/media/...` ou `/uploads/...`) et supprime les objets correspondants dans le bucket privé Supabase Storage.
4. **Rétrocompatibilité locale :** lorsque `SUPABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` ne sont pas définis (dev SQLite local), `storage_service.py` utilise proprement `backend_api/uploads/`.
