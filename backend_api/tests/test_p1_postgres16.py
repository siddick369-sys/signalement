"""
Tests d'intégration réels sur PostgreSQL 16 (P1.1).
Exécutés uniquement si TEST_POSTGRES_URL est défini dans l'environnement.
"""
import importlib
import os
import sys
import threading
import unittest

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

PG_URL = os.environ.get("TEST_POSTGRES_URL", "").strip()


@unittest.skipUnless(PG_URL, "TEST_POSTGRES_URL non défini — test PostgreSQL 16 ignoré")
class P1Postgres16IntegrationTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ["DATABASE_URL"] = PG_URL
        os.environ["APP_ENV"] = "production"
        os.environ["SEED_DEMO_DATA"] = "0"
        os.environ["JWT_SECRET_KEY"] = "test_pg16_secret_key_min_32_bytes_length_ok"
        os.environ["SECRET_KEY"] = "test_pg16_flask_secret_key_ok"

        import config  # noqa: E402
        import main_server  # noqa: E402

        importlib.reload(config)
        importlib.reload(main_server)
        cls.config = config
        cls.main_server = main_server
        cls.main_server.app.config["TESTING"] = True
        cls.client = cls.main_server.app.test_client()
        cls.main_server.init_db()

    def setUp(self):
        conn = self.config.get_db_connection()
        c = conn.cursor()
        c.execute("TRUNCATE TABLE public.signalement_status_history, public.signalement_reactions, public.signalements, public.revoked_tokens, public.users CASCADE")
        conn.commit()
        conn.close()

        self.citizen = self.client.post(
            "/auth/register", json={"username": "pg_citizen", "password": "password123"}
        ).get_json()
        self.admin = self.client.post(
            "/auth/register", json={"username": "pg_admin", "password": "password123"}
        ).get_json()

        conn = self.config.get_db_connection()
        c = conn.cursor()
        c.execute("UPDATE public.users SET role='admin' WHERE id=?", (self.admin["user_id"],))
        conn.commit()
        conn.close()

    def _create_sig(self, token, sid=None):
        payload = {
            "type": "voirie",
            "titre": "Test PG16",
            "description": "Validation PostgreSQL 16 réelle",
            "urgence": "moyen",
            "latitude": 7.32765,
            "longitude": 13.58472,
            "photos": ["https://example.com/a.jpg"],
        }
        if sid:
            payload["id"] = sid
        return self.client.post(
            "/api/signalements",
            json=payload,
            headers={"Authorization": f"Bearer {token}"},
        )

    def test_01_full_lifecycle_and_timestamps_on_pg16(self):
        r = self._create_sig(self.citizen["access_token"])
        self.assertEqual(r.status_code, 201, r.get_data(as_text=True))
        sid = r.get_json()["id"]
        self.assertEqual(r.get_json()["signalement"]["statut"], "RECEIVED")

        headers = {"Authorization": f"Bearer {self.admin['access_token']}"}
        for st in ("UNDER_REVIEW", "IN_PROGRESS", "RESOLVED"):
            res = self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": st, "comment": f"Passage vers {st}"},
                headers=headers,
            )
            self.assertEqual(res.status_code, 200, res.get_data(as_text=True))

        detail = self.client.get(f"/api/signalements/{sid}").get_json()
        self.assertEqual(detail["statut"], "RESOLVED")
        self.assertIsNotNone(detail["updated_at"])

        hist = self.client.get(f"/api/signalements/{sid}/history").get_json()
        self.assertEqual(
            [h["new_status"] for h in hist["history"]],
            ["RECEIVED", "UNDER_REVIEW", "IN_PROGRESS", "RESOLVED"],
        )

    def test_02_reject_with_reason_and_citizen_forbidden_on_pg16(self):
        sid = self._create_sig(self.citizen["access_token"]).get_json()["id"]

        # Citoyen interdit -> 403
        r_forb = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "UNDER_REVIEW"},
            headers={"Authorization": f"Bearer {self.citizen['access_token']}"},
        )
        self.assertEqual(r_forb.status_code, 403)

        # Admin sans motif -> 400
        r_bad = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "REJECTED", "reason": "ok"},
            headers={"Authorization": f"Bearer {self.admin['access_token']}"},
        )
        self.assertEqual(r_bad.status_code, 400)

        # Admin avec motif -> 200
        r_ok = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "REJECTED", "reason": "Doublon déjà traité sur ce secteur."},
            headers={"Authorization": f"Bearer {self.admin['access_token']}"},
        )
        self.assertEqual(r_ok.status_code, 200)
        self.assertEqual(
            r_ok.get_json()["signalement"]["rejection_reason"],
            "Doublon déjà traité sur ce secteur.",
        )

    def test_03_real_concurrent_patch_on_pg16(self):
        sid = self._create_sig(self.citizen["access_token"]).get_json()["id"]
        results = []
        barrier = threading.Barrier(2)

        def worker():
            client = self.main_server.app.test_client()
            barrier.wait()
            res = client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": "UNDER_REVIEW"},
                headers={"Authorization": f"Bearer {self.admin['access_token']}"},
            )
            results.append(res.status_code)

        t1 = threading.Thread(target=worker)
        t2 = threading.Thread(target=worker)
        t1.start()
        t2.start()
        t1.join()
        t2.join()

        self.assertEqual(sorted(results), [200, 409])
        hist = self.client.get(f"/api/signalements/{sid}/history").get_json()
        self.assertEqual(len(hist["history"]), 2)

    def test_04_rls_enabled_on_all_tables_and_blocks_unprivileged_role(self):
        conn = self.config.get_db_connection()
        c = conn.cursor()
        c.execute(
            """SELECT relname, relrowsecurity
               FROM pg_class
               WHERE relnamespace = 'public'::regnamespace
                 AND relname IN ('users', 'signalements', 'signalement_reactions', 'revoked_tokens', 'signalement_status_history')"""
        )
        rows = {r[0]: r[1] for r in c.fetchall()}
        self.assertEqual(len(rows), 5)
        for tbl, enabled in rows.items():
            self.assertTrue(enabled, f"RLS non activée sur {tbl}")

        # Vérifier qu'un rôle non privilégié (simulant anon/authenticated) ne voit aucune ligne
        c.execute("DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon_audit') THEN CREATE ROLE anon_audit NOLOGIN; END IF; END $$;")
        c.execute("GRANT USAGE ON SCHEMA public TO anon_audit")
        c.execute("GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon_audit")
        conn.commit()

        sid = self._create_sig(self.citizen["access_token"]).get_json()["id"]
        self.assertIsNotNone(sid)

        c.execute("SET LOCAL ROLE anon_audit")
        c.execute("SELECT COUNT(*) FROM public.signalement_status_history")
        self.assertEqual(c.fetchone()[0], 0)
        c.execute("SELECT COUNT(*) FROM public.signalements")
        self.assertEqual(c.fetchone()[0], 0)
        conn.rollback()
        conn.close()

    def test_05_legacy_open_and_delete_cascade_on_pg16(self):
        conn = self.config.get_db_connection()
        c = conn.cursor()
        c.execute(
            """INSERT INTO public.signalements
               (id, type, titre, description, latitude, longitude, statut, user_id)
               VALUES(?,?,?,?,?,?,?,?)""",
            ("pg-legacy-1", "voirie", "Ancien PG", "Sans historique", 7.32, 13.58, "ouvert", self.citizen["user_id"]),
        )
        conn.commit()
        conn.close()

        d = self.client.get("/api/signalements/pg-legacy-1").get_json()
        self.assertEqual(d["statut"], "RECEIVED")
        h = self.client.get("/api/signalements/pg-legacy-1/history").get_json()
        self.assertTrue(h["is_legacy_without_history"])

        # Suppression par le créateur
        del_res = self.client.delete(
            "/api/signalements/pg-legacy-1",
            headers={"Authorization": f"Bearer {self.citizen['access_token']}"},
        )
        self.assertEqual(del_res.status_code, 200)


if __name__ == "__main__":
    unittest.main(verbosity=2)
