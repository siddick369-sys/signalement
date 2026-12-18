-- =====================================================================
--  Données de démonstration OPTIONNELLES (à exécuter UNIQUEMENT si souhaité
--  hors production réelle ou pour une base de soutenance vide).
--  NE CRÉE AUCUN COMPTE ADMIN PAR DÉFAUT.
-- =====================================================================

-- Compte citoyen de démonstration (mot de passe : 'password123' haché PBKDF2-SHA256 salé)
-- Remplacer ou supprimer après soutenance si nécessaire.
INSERT INTO public.users (id, username, password_hash, created_at)
VALUES (
    'demo-user-id-001',
    'demo',
    'ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f',
    NOW()
)
ON CONFLICT (username) DO NOTHING;

INSERT INTO public.signalements
(id, type, titre, description, photo_url, photos, latitude, longitude, statut, date_creation,
 user_id, urgence, service_competent, reactions_jaime, reactions_naime_pas, reactions_insister, is_synced)
VALUES
(
    'ngaoundere-01',
    'voirie',
    'Nid-de-poule dangereux à Baladji',
    'Chaussée dégradée près du grand carrefour Baladji à Ngaoundéré',
    '',
    '[]'::jsonb,
    7.32765,
    13.58472,
    'ouvert',
    NOW(),
    'demo-user-id-001',
    'critique',
    'Mairie',
    0, 0, 0, 1
),
(
    'ngaoundere-02',
    'dechets',
    'Dépôt sauvage au Petit Marché',
    'Amas d''ordures encombrant l''accès aux commerces du Petit Marché à Ngaoundéré',
    '',
    '[]'::jsonb,
    7.32100,
    13.57800,
    'ouvert',
    NOW(),
    'demo-user-id-001',
    'moyen',
    'Collecte des déchets',
    0, 0, 0, 1
)
ON CONFLICT (id) DO NOTHING;
