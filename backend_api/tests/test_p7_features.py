"""Tests backend P7 : sécurité upload/magic bytes, rate limiting, profil/avatar, push/notifications, chat avec consentement et modération utilisateurs."""
import base64
import io
import os
import sys
import tempfile
import unittest
from unittest.mock import patch

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

VALID_PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
)


class P7BackendFeaturesTest(unittest.TestCase):
    def setUp(self):
        self.tmpdir = tempfile.TemporaryDirectory()
        self.db_path = os.path.join(self.tmpdir.name, "test_p7.db")
        self.upload_dir = os.path.join(self.tmpdir.name, "uploads")
        os.makedirs(self.upload_dir, exist_ok=True)

        import config
        import db
        import main_server
        import security_utils
        import storage_service

        self._orig_db = config.DB_PATH
        self._orig_upload = config.UPLOAD_DIR
        self._orig_st_upload = storage_service.UPLOAD_DIR
        self._orig_open = config.get_db_connection

        config.DB_PATH = self.db_path
        config.UPLOAD_DIR = self.upload_dir
        storage_service.UPLOAD_DIR = self.upload_dir
        config.get_db_connection = lambda row_factory=None: db.open_connection("", self.db_path, row_factory=row_factory)
        main_server.get_db_connection = config.get_db_connection
        security_utils.rate_limiter.reset()

        main_server.init_db()
        self.app = main_server.app
        self.app.config["TESTING"] = True
        self.client = self.app.test_client()
        self.main_server = main_server
        self.config = config
        self.storage_service = storage_service
        self.security_utils = security_utils

    def tearDown(self):
        self.config.DB_PATH = self._orig_db
        self.config.UPLOAD_DIR = self._orig_upload
        self.storage_service.UPLOAD_DIR = self._orig_st_upload
        self.config.get_db_connection = self._orig_open
        self.main_server.get_db_connection = self._orig_open
        self.tmpdir.cleanup()

    def _register(self, username, password="Password123!"):
        r = self.client.post("/auth/register", json={"username": username, "password": password})
        self.assertEqual(r.status_code, 201, r.get_data(as_text=True))
        d = r.get_json()
        return d["user_id"], d["access_token"]

    def _auth(self, token):
        return {"Authorization": f"Bearer {token}"}

    def _make_admin(self, user_id):
        conn = self.config.get_db_connection()
        conn.cursor().execute("UPDATE users SET role='admin' WHERE id=?", (user_id,))
        conn.commit()
        conn.close()

    def test_01_upload_magic_bytes_and_octet_stream(self):
        _, token = self._register("alice_up")
        # Valid PNG sent as application/octet-stream -> accepted
        r = self.client.post(
            "/api/upload",
            headers=self._auth(token),
            data={"photos": (io.BytesIO(VALID_PNG), "photo.png", "application/octet-stream")},
            content_type="multipart/form-data",
        )
        self.assertEqual(r.status_code, 200, r.get_data(as_text=True))
        self.assertEqual(len(r.get_json()["urls"]), 1)

        # Fake binary disguised as .jpg -> rejected 400
        r_bad = self.client.post(
            "/api/upload",
            headers=self._auth(token),
            data={"photos": (io.BytesIO(b"NOT_AN_IMAGE_PAYLOAD_123456"), "fake.jpg", "image/jpeg")},
            content_type="multipart/form-data",
        )
        self.assertEqual(r_bad.status_code, 400)

    def test_02_profile_and_avatar_lifecycle(self):
        uid, token = self._register("bob_prof")
        r = self.client.post(
            "/api/users/me/avatar",
            headers=self._auth(token),
            data={"avatar": (io.BytesIO(VALID_PNG), "me.png", "image/png")},
            content_type="multipart/form-data",
        )
        self.assertEqual(r.status_code, 200, r.get_data(as_text=True))
        avatar_url = r.get_json()["avatar_url"]
        self.assertTrue(avatar_url)

        pub = self.client.get(f"/api/users/{uid}/public-profile", headers=self._auth(token))
        self.assertEqual(pub.status_code, 200)
        prof = pub.get_json()["profile"]
        self.assertEqual(prof["avatar_url"], avatar_url)
        self.assertNotIn("password_hash", prof)

        del_r = self.client.delete("/api/users/me/avatar", headers=self._auth(token))
        self.assertEqual(del_r.status_code, 200)
        self.assertEqual(del_r.get_json()["avatar_url"], "")

    def test_03_push_tokens_and_notification_preferences(self):
        _, token = self._register("clara_push")
        fcm = "fcm_token_example_1234567890_abcdef"
        r = self.client.post(
            "/api/notifications/push-token",
            headers=self._auth(token),
            json={"token": fcm, "platform": "android"},
        )
        self.assertEqual(r.status_code, 200)

        pref = self.client.patch(
            "/api/notifications/preferences",
            headers=self._auth(token),
            json={"notifications_enabled": False},
        )
        self.assertEqual(pref.status_code, 200)
        self.assertFalse(pref.get_json()["notifications_enabled"])

        rd = self.client.patch("/api/notifications/notif-1/read", headers=self._auth(token))
        self.assertEqual(rd.status_code, 200)

        rm = self.client.delete("/api/notifications/push-token", headers=self._auth(token), json={"token": fcm})
        self.assertEqual(rm.status_code, 200)

    def test_04_chat_consent_privacy_and_blocking(self):
        uid_a, tok_a = self._register("user_a")
        uid_b, tok_b = self._register("user_b")
        _, tok_c = self._register("user_c")

        # Request conversation
        req = self.client.post("/api/chat/conversations", headers=self._auth(tok_a), json={"recipient_id": uid_b})
        self.assertEqual(req.status_code, 201)
        cid = req.get_json()["conversation"]["id"]

        # Messaging before consent -> 403
        pre = self.client.post(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_a), json={"body": "Salut"})
        self.assertEqual(pre.status_code, 403)

        # Requester cannot self-accept -> 403
        self_acc = self.client.post(f"/api/chat/conversations/{cid}/respond", headers=self._auth(tok_a), json={"decision": "accept"})
        self.assertEqual(self_acc.status_code, 403)

        # Recipient accepts -> 200
        acc = self.client.post(f"/api/chat/conversations/{cid}/respond", headers=self._auth(tok_b), json={"decision": "accept"})
        self.assertEqual(acc.status_code, 200)

        # Messaging now works
        msg = self.client.post(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_a), json={"body": "Bonjour !"})
        self.assertEqual(msg.status_code, 201)

        # Third party cannot read -> 403
        spy = self.client.get(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_c))
        self.assertEqual(spy.status_code, 403)

        # Block closes conversation and prevents new messages
        blk = self.client.post(f"/api/users/{uid_a}/block", headers=self._auth(tok_b))
        self.assertEqual(blk.status_code, 200)
        after = self.client.post(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_a), json={"body": "Encore"})
        self.assertEqual(after.status_code, 403)

    def test_05_user_reporting_and_admin_sanctions_block_jwt(self):
        adm_id, adm_tok = self._register("admin_mod")
        self._make_admin(adm_id)
        rep_id, rep_tok = self._register("reporter_1")
        bad_id, bad_tok = self._register("bad_actor")

        # Self report forbidden
        self.assertEqual(
            self.client.post("/api/user-reports", headers=self._auth(rep_tok), json={"reported_user_id": rep_id, "reason": "spam"}).status_code,
            400,
        )
        # Report user
        rr = self.client.post(
            "/api/user-reports",
            headers=self._auth(rep_tok),
            json={"reported_user_id": bad_id, "reason": "harcelement", "description": "Messages abusifs"},
        )
        self.assertEqual(rr.status_code, 201)
        rid = rr.get_json()["id"]

        # Duplicate open report -> 409
        dup = self.client.post("/api/user-reports", headers=self._auth(rep_tok), json={"reported_user_id": bad_id, "reason": "spam"})
        self.assertEqual(dup.status_code, 409)

        # Citizen cannot list admin reports -> 403
        self.assertEqual(self.client.get("/api/admin/user-reports", headers=self._auth(rep_tok)).status_code, 403)

        # Self-moderation forbidden -> 400
        self.assertEqual(
            self.client.post(
                f"/api/admin/users/{adm_id}/sanction",
                headers=self._auth(adm_tok),
                json={"action": "ban", "reason": "Test"},
            ).status_code,
            400,
        )

        # Admin suspends bad_actor -> existing JWT immediately blocked (403)
        san = self.client.post(
            f"/api/admin/users/{bad_id}/sanction",
            headers=self._auth(adm_tok),
            json={"action": "suspend", "duration_hours": 24, "reason": "Harcèlement confirmé", "report_id": rid},
        )
        self.assertEqual(san.status_code, 201)
        blocked_me = self.client.get("/api/users/me/profile", headers=self._auth(bad_tok))
        self.assertEqual(blocked_me.status_code, 403)

        # Reactivate -> access restored (200)
        reac = self.client.post(
            f"/api/admin/users/{bad_id}/sanction",
            headers=self._auth(adm_tok),
            json={"action": "reactivate", "reason": "Fin de sanction"},
        )
        self.assertEqual(reac.status_code, 201)
        self.assertEqual(self.client.get("/api/users/me/profile", headers=self._auth(bad_tok)).status_code, 200)

    def test_06_antibot_server_side_verification(self):
        with patch.dict(os.environ, {"TURNSTILE_SECRET_KEY": "test_secret_key"}):
            # Missing token -> rejected 403 (even if captcha=True is spoofed)
            r = self.client.post("/auth/register", json={"username": "bot_user", "password": "Password123!", "captcha": True})
            self.assertEqual(r.status_code, 403)

    def test_07_rate_limiter_enforces_429(self):
        ok_count = 0
        got_429 = False
        for i in range(15):
            r = self.client.post("/auth/register", json={"username": f"rl_{i}_x", "password": "bad"})
            if r.status_code == 429:
                got_429 = True
                break
            ok_count += 1
        self.assertTrue(got_429)
        self.assertEqual(ok_count, 10)

    def test_08_check_user_active_status_fails_closed_on_db_error(self):
        import p7_features

        _, token = self._register("fail_closed_user")
        with patch.object(p7_features, "get_db_connection", side_effect=RuntimeError("DB connection lost")):
            r = self.client.get("/api/users/me/profile", headers=self._auth(token))
            self.assertEqual(r.status_code, 403)

    def test_09_idor_cross_user_isolation(self):
        uid_a, tok_a = self._register("idor_a")
        uid_b, tok_b = self._register("idor_b")
        uid_c, tok_c = self._register("idor_c")

        # User A creates conversation with User B
        req = self.client.post("/api/chat/conversations", headers=self._auth(tok_a), json={"recipient_id": uid_b})
        self.assertEqual(req.status_code, 201)
        cid = req.get_json()["conversation"]["id"]

        # User C cannot see A<->B in list, respond, read, send, or close
        list_c = self.client.get("/api/chat/conversations", headers=self._auth(tok_c))
        self.assertEqual(list_c.status_code, 200)
        self.assertEqual(list_c.get_json()["conversations"], [])
        self.assertEqual(self.client.post(f"/api/chat/conversations/{cid}/respond", headers=self._auth(tok_c), json={"decision": "accept"}).status_code, 403)
        self.assertEqual(self.client.get(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_c)).status_code, 403)
        self.assertEqual(self.client.post(f"/api/chat/conversations/{cid}/messages", headers=self._auth(tok_c), json={"body": "intrusion"}).status_code, 403)
        self.assertEqual(self.client.post(f"/api/chat/conversations/{cid}/close", headers=self._auth(tok_c)).status_code, 403)

        # User C cannot delete User A's push token
        fcm_a = "fcm_token_user_a_unique_1234567890"
        self.assertEqual(self.client.post("/api/notifications/push-token", headers=self._auth(tok_a), json={"token": fcm_a, "platform": "android"}).status_code, 200)
        self.assertEqual(self.client.delete("/api/notifications/push-token", headers=self._auth(tok_c), json={"token": fcm_a}).status_code, 200)
        conn = self.config.get_db_connection()
        row = conn.cursor().execute("SELECT user_id FROM push_tokens WHERE token=?", (fcm_a,)).fetchone()
        conn.close()
        self.assertIsNotNone(row)
        self.assertEqual(row[0], uid_a)

        # User C cannot access admin user reports or sanctions
        self.assertEqual(self.client.get("/api/admin/user-reports", headers=self._auth(tok_c)).status_code, 403)
        self.assertEqual(self.client.get(f"/api/admin/users/{uid_a}/sanctions", headers=self._auth(tok_c)).status_code, 403)

    def test_10_turnstile_all_response_scenarios(self):
        class _Resp:
            def __init__(self, status_code, payload):
                self.status_code = status_code
                self._payload = payload

            def json(self):
                return self._payload

        with patch.dict(os.environ, {"TURNSTILE_SECRET_KEY": "cf_secret_test"}):
            # Missing token
            ok, _ = self.security_utils.verify_antibot_token(None, "1.2.3.4")
            self.assertFalse(ok)
            # Valid token
            with patch("security_utils.requests.post", return_value=_Resp(200, {"success": True})):
                ok, _ = self.security_utils.verify_antibot_token("valid_turnstile_token_12345", "1.2.3.4")
                self.assertTrue(ok)
            # Invalid token
            with patch("security_utils.requests.post", return_value=_Resp(200, {"success": False, "error-codes": ["invalid-input-response"]})):
                ok, _ = self.security_utils.verify_antibot_token("bad_turnstile_token_12345", "1.2.3.4")
                self.assertFalse(ok)
            # Expired / reused token
            with patch("security_utils.requests.post", return_value=_Resp(200, {"success": False, "error-codes": ["timeout-or-duplicate"]})):
                ok, msg = self.security_utils.verify_antibot_token("reused_turnstile_token_12345", "1.2.3.4")
                self.assertFalse(ok)
                self.assertIn("expiré", msg.lower())
            # Cloudflare unavailable
            with patch("security_utils.requests.post", side_effect=RuntimeError("timeout")):
                ok, _ = self.security_utils.verify_antibot_token("valid_turnstile_token_12345", "1.2.3.4")
                self.assertFalse(ok)

    def test_11_fcm_oauth2_refresh_and_stale_token_cleanup(self):
        import p7_features

        uid, tok = self._register("fcm_oauth_user")
        fcm_tok = "fcm_device_token_stale_1234567890"
        self.assertEqual(
            self.client.post("/api/notifications/push-token", headers=self._auth(tok), json={"token": fcm_tok, "platform": "android"}).status_code,
            200,
        )

        class _FakeCreds:
            def __init__(self):
                self.token = "tok_1"
                self.valid = True
                self.refreshes = 0

            def refresh(self, _req):
                self.refreshes += 1
                self.token = f"tok_{self.refreshes + 1}"

        class _Resp:
            def __init__(self, status_code):
                self.status_code = status_code

        fake_creds = _FakeCreds()
        # First call returns 401 -> refreshes token -> second returns 404 -> deletes stale push token
        with patch.object(p7_features, "_get_fcm_oauth_credentials", return_value=(fake_creds, "demo-proj")):
            with patch("p7_features.requests.post", side_effect=[_Resp(401), _Resp(404)]):
                sent = p7_features.send_fcm_push_if_configured(uid, "Titre", "Corps")
                self.assertEqual(sent, 0)
                self.assertEqual(fake_creds.refreshes, 1)

        conn = self.config.get_db_connection()
        rem = conn.cursor().execute("SELECT count(*) FROM push_tokens WHERE user_id=?", (uid,)).fetchone()[0]
        conn.close()
        self.assertEqual(rem, 0)


if __name__ == "__main__":
    unittest.main()
