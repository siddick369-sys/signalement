"""
Tests automatisés P1 — Cycle de vie complet des signalements.
Utilise une base SQLite temporaire isolée (ne touche jamais signalements.db).
"""
import os
import sys
import tempfile
import unittest
from unittest.mock import patch

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

# Forcer mode dev SQLite isolé avant import de config/main_server
os.environ["APP_ENV"] = "development"
os.environ["DATABASE_URL"] = ""
os.environ["SEED_DEMO_DATA"] = "0"

import config  # noqa: E402
import db  # noqa: E402
import main_server  # noqa: E402


class P1LifecycleBackendTest(unittest.TestCase):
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

        # Créer un citoyen et un admin via helpers de test (aucun admin par défaut en prod)
        self.citizen_token = self._register_user("citoyen_p1", "pass1234")["access_token"]
        admin_resp = self._register_user("admin_p1", "pass1234")
        self.admin_id = admin_resp["user_id"]
        self.admin_token = admin_resp["access_token"]
        self._set_role(self.admin_id, "admin")

    def tearDown(self):
        config.DB_PATH = self._orig_db_path
        if os.path.exists(self._tmp_path):
            try:
                os.remove(self._tmp_path)
            except OSError:
                pass

    def _register_user(self, username, password):
        res = self.client.post("/auth/register", json={"username": username, "password": password})
        self.assertEqual(res.status_code, 201, res.get_data(as_text=True))
        return res.get_json()

    def _set_role(self, user_id, role):
        conn = config.get_db_connection()
        c = conn.cursor()
        c.execute("UPDATE users SET role=? WHERE id=?", (role, user_id))
        conn.commit()
        conn.close()

    def _create_signalement(self, token, sid=None):
        payload = {
            "type": "voirie",
            "titre": "Nid-de-poule test P1",
            "description": "Chaussée très dégradée devant le marché",
            "urgence": "critique",
            "latitude": 7.32765,
            "longitude": 13.58472,
        }
        if sid:
            payload["id"] = sid
        return self.client.post(
            "/api/signalements",
            json=payload,
            headers={"Authorization": f"Bearer {token}"},
        )

    def test_01_create_sets_received_and_initial_history(self):
        res = self._create_signalement(self.citizen_token)
        self.assertEqual(res.status_code, 201)
        data = res.get_json()
        sid = data["id"]
        self.assertEqual(data["signalement"]["statut"], "RECEIVED")
        self.assertEqual(data["signalement"]["status_label"], "Reçu")

        hres = self.client.get(f"/api/signalements/{sid}/history")
        self.assertEqual(hres.status_code, 200)
        hdata = hres.get_json()
        self.assertEqual(hdata["current_status"], "RECEIVED")
        self.assertEqual(len(hdata["history"]), 1)
        self.assertFalse(hdata["is_legacy_without_history"])
        self.assertIsNone(hdata["history"][0]["previous_status"])
        self.assertEqual(hdata["history"][0]["new_status"], "RECEIVED")
        # Aucun ID utilisateur privé exposé publiquement
        self.assertNotIn("changed_by", hdata["history"][0])

    def test_02_valid_full_lifecycle_and_chronological_history(self):
        sid = self._create_signalement(self.citizen_token).get_json()["id"]
        headers = {"Authorization": f"Bearer {self.admin_token}"}

        for target, comment in [
            ("UNDER_REVIEW", "Prise en charge par la mairie"),
            ("IN_PROGRESS", "Équipe envoyée sur place"),
            ("RESOLVED", "Nid-de-poule rebouché"),
        ]:
            r = self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": target, "comment": comment},
                headers=headers,
            )
            self.assertEqual(r.status_code, 200, r.get_data(as_text=True))
            self.assertEqual(r.get_json()["signalement"]["statut"], target)

        detail = self.client.get(f"/api/signalements/{sid}").get_json()
        self.assertEqual(detail["statut"], "RESOLVED")
        self.assertEqual(detail["status_label"], "Résolu")

        hdata = self.client.get(f"/api/signalements/{sid}/history").get_json()
        statuses = [e["new_status"] for e in hdata["history"]]
        self.assertEqual(statuses, ["RECEIVED", "UNDER_REVIEW", "IN_PROGRESS", "RESOLVED"])

    def test_03_invalid_transitions_rejected_with_409(self):
        sid = self._create_signalement(self.citizen_token).get_json()["id"]
        headers = {"Authorization": f"Bearer {self.admin_token}"}

        # Saut d'étape interdit
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "RESOLVED"}, headers=headers)
        self.assertEqual(r.status_code, 409)
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "IN_PROGRESS"}, headers=headers)
        self.assertEqual(r.status_code, 409)
        # Transition identique (doublon)
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "RECEIVED"}, headers=headers)
        self.assertEqual(r.status_code, 409)

        # Passer à UNDER_REVIEW puis tenter retour arrière
        self.assertEqual(
            self.client.patch(f"/api/signalements/{sid}/status", json={"status": "UNDER_REVIEW"}, headers=headers).status_code,
            200,
        )
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "RECEIVED"}, headers=headers)
        self.assertEqual(r.status_code, 409)

        # Vérifier qu'aucun événement parasite n'a été créé
        hdata = self.client.get(f"/api/signalements/{sid}/history").get_json()
        self.assertEqual(len(hdata["history"]), 2)

    def test_04_reject_requires_reason_and_terminal_status_locked(self):
        sid = self._create_signalement(self.citizen_token).get_json()["id"]
        headers = {"Authorization": f"Bearer {self.admin_token}"}

        # Sans motif -> 400
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "REJECTED"}, headers=headers)
        self.assertEqual(r.status_code, 400)
        # Motif trop court -> 400
        r = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "REJECTED", "reason": "non"},
            headers=headers,
        )
        self.assertEqual(r.status_code, 400)
        # Motif valide -> 200
        r = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "REJECTED", "reason": "Signalement hors commune de Ngaoundéré."},
            headers=headers,
        )
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.get_json()["signalement"]["rejection_reason"], "Signalement hors commune de Ngaoundéré.")

        # Statut terminal verrouillé -> 409
        r2 = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "UNDER_REVIEW"}, headers=headers)
        self.assertEqual(r2.status_code, 409)

    def test_05_authorization_and_unauthenticated_and_not_found(self):
        sid = self._create_signalement(self.citizen_token).get_json()["id"]

        # Non authentifié -> 401
        r = self.client.patch(f"/api/signalements/{sid}/status", json={"status": "UNDER_REVIEW"})
        self.assertEqual(r.status_code, 401)

        # Citoyen simple -> 403
        r = self.client.patch(
            f"/api/signalements/{sid}/status",
            json={"status": "UNDER_REVIEW"},
            headers={"Authorization": f"Bearer {self.citizen_token}"},
        )
        self.assertEqual(r.status_code, 403)

        # Inexistant -> 404
        self.assertEqual(self.client.get("/api/signalements/inconnu-999").status_code, 404)
        self.assertEqual(self.client.get("/api/signalements/inconnu-999/history").status_code, 404)
        self.assertEqual(
            self.client.patch(
                "/api/signalements/inconnu-999/status",
                json={"status": "UNDER_REVIEW"},
                headers={"Authorization": f"Bearer {self.admin_token}"},
            ).status_code,
            404,
        )

    def test_06_idempotent_b8_sync_and_immutable_history_routes(self):
        sid = "offline-b8-idempotent-1"
        r1 = self._create_signalement(self.citizen_token, sid=sid)
        self.assertEqual(r1.status_code, 201)
        r2 = self._create_signalement(self.citizen_token, sid=sid)
        self.assertEqual(r2.status_code, 200)

        hdata = self.client.get(f"/api/signalements/{sid}/history").get_json()
        self.assertEqual(hdata["total"], 1)

        # Historique non modifiable directement
        self.assertEqual(self.client.delete(f"/api/signalements/{sid}/history").status_code, 405)
        self.assertEqual(self.client.put(f"/api/signalements/{sid}/history", json={}).status_code, 405)
        self.assertEqual(self.client.patch(f"/api/signalements/{sid}/history", json={}).status_code, 405)

    def test_07_legacy_open_signalement_without_history(self):
        conn = config.get_db_connection()
        c = conn.cursor()
        c.execute(
            """INSERT INTO signalements
               (id, type, titre, description, photo_url, photos, latitude, longitude, statut, date_creation, user_id, urgence, service_competent)
               VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)""",
            (
                "legacy-001", "voirie", "Ancien dossier", "Créé avant P1", "", "[]",
                7.32, 13.58, "ouvert", "2026-12-01T10:00:00+00:00", self.admin_id, "faible", "Mairie",
            ),
        )
        conn.commit()
        conn.close()

        detail = self.client.get("/api/signalements/legacy-001").get_json()
        self.assertEqual(detail["statut"], "RECEIVED")
        self.assertEqual(detail["status_label"], "Reçu")

        hdata = self.client.get("/api/signalements/legacy-001/history").get_json()
        self.assertTrue(hdata["is_legacy_without_history"])
        self.assertEqual(hdata["history"], [])

    def test_08_concurrent_update_conflict_guard(self):
        sid = self._create_signalement(self.citizen_token).get_json()["id"]
        headers = {"Authorization": f"Bearer {self.admin_token}"}

        # Simuler rowcount == 0 sur l'UPDATE (une autre requête a gagné la course)
        orig_prop = db.CompatCursor.rowcount
        with patch.object(db.CompatCursor, "rowcount", new=0):
            r = self.client.patch(
                f"/api/signalements/{sid}/status",
                json={"status": "UNDER_REVIEW"},
                headers=headers,
            )
            self.assertEqual(r.status_code, 409)

        # Restaurer et vérifier aucun historique parasite
        self.assertIsNotNone(orig_prop)
        hdata = self.client.get(f"/api/signalements/{sid}/history").get_json()
        self.assertEqual(len(hdata["history"]), 1)

    def test_09_sql_placeholder_translation_postgres_compat(self):
        sql = "UPDATE signalements SET statut=?, updated_at=? WHERE id=? AND statut IN (?,?)"
        translated = db.translate_qmark_to_percent_s(sql)
        self.assertEqual(
            translated,
            "UPDATE signalements SET statut=%s, updated_at=%s WHERE id=%s AND statut IN (%s,%s)",
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
