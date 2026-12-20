"""
Tests automatisés P2 — Administration, Modération, Rôles & Journal d'Audit.
Base SQLite temporaire isolée (ne touche jamais signalements.db ni la prod).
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


class P2AdminModerationTest(unittest.TestCase):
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

        self.citizen = self._register("p2_citizen", "pass1234")
        self.moderator = self._register("p2_mod", "pass1234")
        self.admin = self._register("p2_admin", "pass1234")
        self._set_role(self.moderator["user_id"], "moderator")
        self._set_role(self.admin["user_id"], "admin")

    def tearDown(self):
        config.DB_PATH = self._orig_db_path
        if os.path.exists(self._tmp_path):
            try:
                os.remove(self._tmp_path)
            except OSError:
                pass

    def _register(self, username, password):
        r = self.client.post("/auth/register", json={"username": username, "password": password})
        self.assertEqual(r.status_code, 201)
        return r.get_json()

    def _set_role(self, user_id, role):
        conn = config.get_db_connection()
        c = conn.cursor()
        c.execute("UPDATE users SET role=? WHERE id=?", (role, user_id))
        conn.commit()
        conn.close()

    def _hdr(self, user):
        return {"Authorization": f"Bearer {user['access_token']}"}

    def _create_sig(self, titre, urgence="faible", sig_type="voirie"):
        r = self.client.post(
            "/api/signalements",
            json={
                "type": sig_type,
                "titre": titre,
                "description": f"Description pour {titre}",
                "urgence": urgence,
                "latitude": 7.32,
                "longitude": 13.58,
            },
            headers=self._hdr(self.citizen),
        )
        self.assertEqual(r.status_code, 201)
        return r.get_json()["id"]

    def test_01_auth_me_returns_authoritative_db_role(self):
        self.assertEqual(self.client.get("/auth/me", headers=self._hdr(self.citizen)).get_json()["role"], "citizen")
        self.assertEqual(self.client.get("/auth/me", headers=self._hdr(self.moderator)).get_json()["role"], "moderator")
        self.assertEqual(self.client.get("/auth/me", headers=self._hdr(self.admin)).get_json()["role"], "admin")

    def test_02_role_matrix_access_control(self):
        # Citoyen bloqué partout en admin/modération
        for path in ("/api/admin/stats", "/api/admin/signalements", "/api/admin/users", "/api/admin/audit-logs"):
            self.assertEqual(self.client.get(path, headers=self._hdr(self.citizen)).status_code, 403)
            self.assertEqual(self.client.get(path).status_code, 401)

        # Modérateur : autorisé stats & signalements, interdit users & audit-logs & role change
        self.assertEqual(self.client.get("/api/admin/stats", headers=self._hdr(self.moderator)).status_code, 200)
        self.assertEqual(self.client.get("/api/admin/signalements", headers=self._hdr(self.moderator)).status_code, 200)
        self.assertEqual(self.client.get("/api/admin/users", headers=self._hdr(self.moderator)).status_code, 403)
        self.assertEqual(self.client.get("/api/admin/audit-logs", headers=self._hdr(self.moderator)).status_code, 403)
        self.assertEqual(
            self.client.patch(
                f"/api/admin/users/{self.citizen['user_id']}/role",
                json={"role": "admin"},
                headers=self._hdr(self.moderator),
            ).status_code,
            403,
        )

        # Admin : tout autorisé
        for path in ("/api/admin/stats", "/api/admin/signalements", "/api/admin/users", "/api/admin/audit-logs"):
            self.assertEqual(self.client.get(path, headers=self._hdr(self.admin)).status_code, 200)

    def test_03_admin_stats_and_filters_and_search(self):
        s1 = self._create_sig("Nid de poule Baladji", urgence="critique", sig_type="voirie")
        s2 = self._create_sig("Tas ordures Petit Marche", urgence="moyen", sig_type="dechets")
        self.client.patch(
            f"/api/signalements/{s1}/status",
            json={"status": "UNDER_REVIEW"},
            headers=self._hdr(self.moderator),
        )
        stats = self.client.get("/api/admin/stats", headers=self._hdr(self.moderator)).get_json()
        self.assertEqual(stats["total"], 2)
        self.assertEqual(stats["by_status"]["UNDER_REVIEW"], 1)
        self.assertEqual(stats["by_status"]["RECEIVED"], 1)
        self.assertEqual(stats["urgent_open"], 1)

        # Filtre combiné status + search
        res = self.client.get(
            "/api/admin/signalements?status=RECEIVED&q=ordures",
            headers=self._hdr(self.moderator),
        ).get_json()
        self.assertEqual(res["total"], 1)
        self.assertEqual(res["signalements"][0]["id"], s2)

    def test_04_role_management_protections_and_audit_logs(self):
        # Jamais password_hash dans /api/admin/users
        users_res = self.client.get("/api/admin/users", headers=self._hdr(self.admin)).get_json()
        for u in users_res["users"]:
            self.assertNotIn("password_hash", u)

        # Auto-modification interdite -> 409
        r_self = self.client.patch(
            f"/api/admin/users/{self.admin['user_id']}/role",
            json={"role": "citizen"},
            headers=self._hdr(self.admin),
        )
        self.assertEqual(r_self.status_code, 409)

        # Promotion citoyen -> moderator puis audit log vérifié
        r_up = self.client.patch(
            f"/api/admin/users/{self.citizen['user_id']}/role",
            json={"role": "moderator"},
            headers=self._hdr(self.admin),
        )
        self.assertEqual(r_up.status_code, 200)
        self.assertEqual(r_up.get_json()["user"]["role"], "moderator")

        # Audit log contient ROLE_CHANGE et est non modifiable
        logs = self.client.get("/api/admin/audit-logs", headers=self._hdr(self.admin)).get_json()
        self.assertTrue(any(l["action"] == "ROLE_CHANGE" and l["resource_id"] == self.citizen["user_id"] for l in logs["logs"]))
        self.assertEqual(self.client.delete("/api/admin/audit-logs", headers=self._hdr(self.admin)).status_code, 405)

    def test_05_reject_creates_status_reject_audit_log(self):
        sid = self._create_sig("Signalement faux")
        r = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "REJECTED", "reason": "Hors périmètre communal."},
            headers=self._hdr(self.moderator),
        )
        self.assertEqual(r.status_code, 200)
        logs = self.client.get("/api/admin/audit-logs", headers=self._hdr(self.admin)).get_json()
        self.assertTrue(any(l["action"] == "STATUS_REJECT" and l["resource_id"] == sid for l in logs["logs"]))


if __name__ == "__main__":
    unittest.main(verbosity=2)
