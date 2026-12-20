# P7_2_POSTGRES17_VALIDATION — Statut PostgreSQL 17 (LOT 3)

**Statut :** **`VALIDATED WITH LIMITATIONS`**

- **Limitation explicite conservée :** aucune instance PostgreSQL 17 locale n'est disponible (le téléchargement Docker Hub de `postgres:17-alpine` est resté bloqué), et les environnements Supabase Staging/Production (`17.12.0.010`) n'ont pas été modifiés conformément aux interdictions de la mission.
- **Ce qui a été réellement validé :** l'ensemble des migrations (`001`, `003`, `004`, `005`, `006`) en double passe, les 13 tables/RLS, `test_p1_postgres16.py` (`5/5 PASS`) et le parcours E2E P7 (`PG_P7_E2E_OK`) sur **PostgreSQL 16.15** (`postgres:16-alpine` Docker isolé).
- **Aucune affirmation infondée :** PostgreSQL 17.12 n'est **pas** déclaré testé localement ; la vérification finale sur PostgreSQL 17.12 aura lieu lors de l'application autorisée de `006_p7_features.sql` en Production.
