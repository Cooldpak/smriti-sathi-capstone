import os
import tempfile
import unittest
from datetime import datetime, timedelta

from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from backend.app import main

class ApiLogicTests(unittest.TestCase):
    def setUp(self):
        fd, self.path = tempfile.mkstemp(suffix=".sqlite3")
        os.close(fd)
        self.engine = create_engine("sqlite:///" + self.path, connect_args={"check_same_thread": False})
        main.Base.metadata.create_all(self.engine)
        self.db = Session(self.engine, expire_on_commit=False)
        main.register(main.Register(email="care@example.test", name="Caregiver", password="secure-password-123"), self.db)
        self.caregiver = self.db.scalar(select(main.User).where(main.User.email == "care@example.test"))

    def tearDown(self):
        self.db.close(); self.engine.dispose(); os.unlink(self.path)

    def create_patient(self):
        created = main.create_patient(main.PatientIn(name="Demo Patient", language="en", consent=True), self.caregiver, self.db)
        return created["id"]

    def test_patient_claim_is_one_time_and_relationship_scoped(self):
        pid = self.create_patient()
        code = main.create_claim_code(pid, self.caregiver, self.db)["claim_code"]
        result = main.claim_patient(main.PatientClaimIn(code=code, email="patient@example.test", name="Patient", password="secure-password-456"), self.db)
        self.assertEqual(result["role"], "patient")
        patient_user = self.db.scalar(select(main.User).where(main.User.email == "patient@example.test"))
        self.assertEqual(main.my_patient(patient_user, self.db)["id"], pid)
        with self.assertRaises(main.HTTPException):
            main.claim_patient(main.PatientClaimIn(code=code, email="again@example.test", name="Other", password="secure-password-789"), self.db)
        outsider = main.User(email="other@example.test", name="Other", role="caregiver", password_hash="x")
        self.db.add(outsider); self.db.commit()
        with self.assertRaises(main.HTTPException): main.patient_access(pid, outsider, self.db)

    def test_sessions_are_idempotent_and_reminders_create_missed_alerts(self):
        pid = self.create_patient()
        payload = main.GameIn(client_id="offline-1", game="memory-match", accuracy=.9, response_time=.2, error_rate=.1, level=3)
        first = main.save_session(pid, payload, self.caregiver, self.db)
        again = main.save_session(pid, payload, self.caregiver, self.db)
        self.assertFalse(first.get("duplicate", False))
        self.assertTrue(again["duplicate"])
        reminder = main.create_reminder(pid, main.ReminderIn(title="Water", kind="hydration", due_at=datetime.utcnow()-timedelta(minutes=2)), self.caregiver, self.db)
        result = main.alerts(pid, self.caregiver, self.db)
        self.assertEqual(len(result), 1)
        self.assertIn("missed", result[0]["message"].lower())
        row = self.db.get(main.Reminder, reminder["id"])
        self.assertEqual(row.status, "missed")

    def test_registration_rejects_role_escalation_and_login_checks_password(self):
        with self.assertRaises(main.HTTPException):
            main.register(main.Register(email="admin@example.test", name="Admin", password="secure-password-000", role="admin"), self.db)
        with self.assertRaises(main.HTTPException):
            main.login(main.Login(email="care@example.test", password="not-the-password"), self.db)
        token = main.login(main.Login(email="care@example.test", password="secure-password-123"), self.db)
        self.assertEqual(token["token_type"], "bearer")

if __name__ == "__main__": unittest.main()
