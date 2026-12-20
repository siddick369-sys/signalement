"""
Tests automatisés P3 (P3.1 Filtres/Tri, P3.2 Notifications, P3.3 Preuve Résolution, P3.4 Export CSV).
Base SQLite temporaire isolée.
"""
import os
import sys
import tempfile
import unittest

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

os.environ["APP_ENV"] = "development"
os.environ["DATABASE_URL"] = ""
os.environ["SEED_DEMO_DATA"] = "0"

import config  # noqa: E402
import main_server  # noqa: E402


class P3EvolutionTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
        self._tmp_path = self._tmp.name
        self._tmp.close()

        self._orig_db_path = config.DB_PATH
        config.DB_PATH = self._tmp_path
        main_server.app.config["TESTING"] = True
        self.client = main_server.app.test_client()
        main_server.rate_limiter.reset()
        main_server.init_db()

        self.c1 = self._register("p3_cit1", "pass1234")
        self.c2 = self._register("p3_cit2", "pass1234")
        self.mod = self._register("p3_mod", "pass1234")
        self.adm = self._register("p3_adm", "pass1234")
        self._set_role(self.mod["user_id"], "moderator")
        self._set_role(self.adm["user_id"], "admin")

    def tearDown(self):
        config.DB_PATH = self._orig_db_path
        if os.path.exists(self._tmp_path):
            try:
                os.remove(self._tmp_path)
            except OSError:
                pass

    def _register(self, u, p):
        r = self.client.post("/auth/register", json={"username": u, "password": p})
        self.assertEqual(r.status_code, 201)
        return r.get_json()

    def _set_role(self, uid, role):
        conn = config.get_db_connection()
        c = conn.cursor()
        c.execute("UPDATE users SET role=? WHERE id=?", (role, uid))
        conn.commit()
        conn.close()

    def _hdr(self, user):
        return {"Authorization": f"Bearer {user['access_token']}"}

    def _create_sig(self, user, titre, sig_type="voirie", urgence="faible"):
        r = self.client.post(
            "/api/signalements",
            json={
                "type": sig_type,
                "titre": titre,
                "description": f"Desc {titre}",
                "urgence": urgence,
                "latitude": 7.32,
                "longitude": 13.58,
            },
            headers=self._hdr(user),
        )
        self.assertEqual(r.status_code, 201)
        return r.get_json()["id"]

    def test_01_p3_1_filters_sort_and_mine(self):
        self._create_sig(self.c1, "Route faible", sig_type="voirie", urgence="faible")
        s2 = self._create_sig(self.c2, "Feu critique", sig_type="incendie", urgence="critique")

        # mine=1 sans auth -> 401
        self.assertEqual(self.client.get("/api/signalements?mine=1").status_code, 401)
        # mine=1 avec c1 -> 1 seul
        r_mine = self.client.get("/api/signalements?mine=1", headers=self._hdr(self.c1)).get_json()
        self.assertEqual(r_mine["total"], 1)

        # sort=urgence -> critique en premier
        r_urg = self.client.get("/api/signalements?sort=urgence").get_json()
        self.assertEqual(r_urg["signalements"][0]["id"], s2)

        # filtre combiné type + urgence
        r_filt = self.client.get("/api/signalements?type=incendie&urgence=critique").get_json()
        self.assertEqual(r_filt["total"], 1)

    def test_02_p3_2_notifications_and_p3_3_resolution_photo(self):
        sid = self._create_sig(self.c1, "Trou avenue")
        self.assertEqual(self.client.get("/api/notifications").status_code, 401)

        # Initialement 0 notification (création exclue)
        self.assertEqual(
            len(self.client.get("/api/notifications", headers=self._hdr(self.c1)).get_json()["notifications"]),
            0,
        )

        # Transitions jusqu'à RESOLVED avec photo de preuve
        self.assertEqual(
            self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": "UNDER_REVIEW"},
                headers=self._hdr(self.mod),
            ).status_code,
            200,
        )
        self.assertEqual(
            self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": "IN_PROGRESS"},
                headers=self._hdr(self.mod),
            ).status_code,
            200,
        )
        # URL invalide refusée -> 400
        self.assertEqual(
            self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": "RESOLVED", "resolution_photo_url": "javascript:alert(1)"},
                headers=self._hdr(self.mod),
            ).status_code,
            400,
        )
        # URL valide -> 200
        r_res = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={
                "status": "RESOLVED",
                "comment": "Chaussée réparée",
                "resolution_photo_url": "https://example.com/apres.jpg",
            },
            headers=self._hdr(self.mod),
        )
        self.assertEqual(r_res.status_code, 200)
        self.assertEqual(r_res.get_json()["signalement"]["resolution_photo_url"], "https://example.com/apres.jpg")

        # c1 reçoit 3 notifications, c2 en reçoit 0
        n1 = self.client.get("/api/notifications", headers=self._hdr(self.c1)).get_json()["notifications"]
        n2 = self.client.get("/api/notifications", headers=self._hdr(self.c2)).get_json()["notifications"]
        self.assertEqual(len(n1), 3)
        self.assertEqual(len(n2), 0)
        self.assertEqual(n1[0]["new_status"], "RESOLVED")

    def test_03_p3_4_csv_export_permissions_and_injection_protection(self):
        self._create_sig(self.c1, "=CMD('calc')")

        self.assertEqual(self.client.get("/api/admin/signalements/export").status_code, 401)
        self.assertEqual(
            self.client.get("/api/admin/signalements/export", headers=self._hdr(self.c1)).status_code,
            403,
        )
        self.assertEqual(
            self.client.get("/api/admin/signalements/export", headers=self._hdr(self.mod)).status_code,
            403,
        )

        r_csv = self.client.get("/api/admin/signalements/export", headers=self._hdr(self.adm))
        self.assertEqual(r_csv.status_code, 200)
        text = r_csv.get_data(as_text=True)
        self.assertIn("'=CMD('calc')", text)

        logs = self.client.get("/api/admin/audit-logs", headers=self._hdr(self.adm)).get_json()["logs"]
        self.assertTrue(any(l["action"] == "CSV_EXPORT" for l in logs))


if __name__ == "__main__":
    unittest.main(verbosity=2)
