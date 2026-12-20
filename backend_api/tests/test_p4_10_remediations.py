"""
Tests P4.10 — Remédiations ciblées (P4-R1 CORS/Host, P4-R2 CSV atomique, P4-R4 URL résolution, P4-R6 troncature).
"""
import os
import sys
import tempfile
import unittest
from unittest.mock import patch
from flask import Flask

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

os.environ["APP_ENV"] = "development"
os.environ["DATABASE_URL"] = ""
os.environ["SEED_DEMO_DATA"] = "0"

import config  # noqa: E402
import main_server  # noqa: E402


class P410RemediationTest(unittest.TestCase):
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

        self.cit = self._register("p410_cit", "pass1234")
        self.mod = self._register("p410_mod", "pass1234")
        self.adm = self._register("p410_adm", "pass1234")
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

    def test_01_p4_r1_production_requires_allowed_hosts(self):
        dummy = Flask("test_empty_hosts")
        with self.assertRaises(RuntimeError):
            main_server.configure_security(dummy, is_production=True, allowed_hosts=[], cors_origins=[])

    def test_02_p4_r1_production_cors_never_wildcard(self):
        # Prod sans CORS_ALLOWED_ORIGINS : aucune origine tierce n'obtient '*'
        prod_no_cors = Flask("prod_no_cors")

        @prod_no_cors.route("/ping")
        def _p1():
            return {"ok": True}, 200

        main_server.configure_security(prod_no_cors, is_production=True, allowed_hosts=["api.example.com"], cors_origins=[])
        res = prod_no_cors.test_client().get("/ping", headers={"Origin": "https://evil.example"})
        self.assertNotIn("Access-Control-Allow-Origin", res.headers)

        # Prod avec CORS_ALLOWED_ORIGINS explicite
        prod_with_cors = Flask("prod_with_cors")

        @prod_with_cors.route("/ping")
        def _p2():
            return {"ok": True}, 200

        main_server.configure_security(
            prod_with_cors,
            is_production=True,
            allowed_hosts=["api.example.com"],
            cors_origins=["https://web.example.com"],
        )
        c = prod_with_cors.test_client()
        ok_res = c.get("/ping", headers={"Origin": "https://web.example.com"})
        self.assertEqual(ok_res.headers.get("Access-Control-Allow-Origin"), "https://web.example.com")
        bad_res = c.get("/ping", headers={"Origin": "https://evil.example"})
        self.assertNotIn("Access-Control-Allow-Origin", bad_res.headers)

    def test_03_p4_r1_host_header_enforcement(self):
        orig_hosts = main_server.ALLOWED_HOSTS
        try:
            main_server.ALLOWED_HOSTS = ["signalement.onrender.com"]
            bad = self.client.get("/api/signalements", headers={"Host": "evil.example.com"})
            self.assertEqual(bad.status_code, 400)
            ok = self.client.get("/api/signalements", headers={"Host": "signalement.onrender.com"})
            self.assertEqual(ok.status_code, 200)
        finally:
            main_server.ALLOWED_HOSTS = orig_hosts

    def test_04_p4_r2_csv_export_fails_500_if_audit_fails(self):
        # Citoyen & modérateur toujours refusés
        self.assertEqual(self.client.get("/api/admin/signalements/export", headers=self._hdr(self.cit)).status_code, 403)
        self.assertEqual(self.client.get("/api/admin/signalements/export", headers=self._hdr(self.mod)).status_code, 403)

        # Export normal -> 200 + en-têtes P4-R6
        ok_res = self.client.get("/api/admin/signalements/export", headers=self._hdr(self.adm))
        self.assertEqual(ok_res.status_code, 200)
        self.assertEqual(ok_res.headers.get("X-Export-Truncated"), "false")
        self.assertEqual(ok_res.headers.get("X-Export-Limit"), "2000")

        # Échec volontaire de l'écriture audit_logs -> HTTP 500, aucun CSV retourné
        with patch.object(main_server, "_record_audit_log", side_effect=RuntimeError("DB audit write failure")):
            fail_res = self.client.get("/api/admin/signalements/export", headers=self._hdr(self.adm))
            self.assertEqual(fail_res.status_code, 500)
            self.assertIn("audit", fail_res.get_json()["error"].lower())

    def test_05_p4_r4_resolution_photo_url_validation(self):
        self.assertTrue(main_server._is_valid_resolution_photo_url("", is_production=True))
        self.assertTrue(main_server._is_valid_resolution_photo_url("https://cdn.example.com/a.jpg", is_production=True))
        self.assertTrue(main_server._is_valid_resolution_photo_url("/api/media/abc123.jpg", is_production=True))
        self.assertFalse(main_server._is_valid_resolution_photo_url("http://insecure.example.com/a.jpg", is_production=True))
        self.assertTrue(main_server._is_valid_resolution_photo_url("http://192.168.1.10:5000/api/media/a.jpg", is_production=False))
        self.assertFalse(main_server._is_valid_resolution_photo_url("javascript:alert(1)", is_production=True))
        self.assertFalse(main_server._is_valid_resolution_photo_url("/api/media/../etc/passwd", is_production=True))


if __name__ == "__main__":
    unittest.main(verbosity=2)
