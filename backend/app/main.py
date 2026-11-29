"""Smriti Sathi API: accessible cognitive engagement and memory assistance."""
from datetime import datetime, timedelta, timezone
import os
import hashlib
import secrets
from typing import Optional

from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import OAuth2PasswordBearer
from dotenv import load_dotenv
from jose import JWTError, jwt
from pwdlib import PasswordHash
from pydantic import BaseModel, Field
from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, Text, create_engine, select
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, sessionmaker
from .adaptive import next_level, performance_score

load_dotenv()
DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./smriti_sathi.db")
SECRET = os.getenv("JWT_SECRET", "development-only-change-me")
if DATABASE_URL.startswith("postgres://"):
    DATABASE_URL = "postgresql+psycopg://" + DATABASE_URL[len("postgres://"):]
elif DATABASE_URL.startswith("postgresql://"):
    DATABASE_URL = "postgresql+psycopg://" + DATABASE_URL[len("postgresql://"):]
if os.getenv("VERCEL"):
    if not DATABASE_URL.startswith(("postgresql://", "postgresql+psycopg://")):
        raise RuntimeError("Set DATABASE_URL to a persistent PostgreSQL database in Vercel project settings.")
    if SECRET == "development-only-change-me" or len(SECRET) < 32:
        raise RuntimeError("Set JWT_SECRET to a random value of at least 32 characters in Vercel project settings.")
engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {})
SessionLocal = sessionmaker(engine, expire_on_commit=False)
passwords = PasswordHash.recommended()
oauth = OAuth2PasswordBearer(tokenUrl="/auth/login")
app = FastAPI(title="Smriti Sathi", version="0.1.0", description="Cognitive engagement and memory assistance; not a diagnostic system.")
app.add_middleware(CORSMiddleware, allow_origins=["http://127.0.0.1:8080", "http://localhost:8080"], allow_credentials=False, allow_methods=["GET", "POST", "PATCH", "PUT", "DELETE", "OPTIONS"], allow_headers=["Authorization", "Content-Type"])

class Base(DeclarativeBase): pass

class User(Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(String(254), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(120))
    role: Mapped[str] = mapped_column(String(20))
    password_hash: Mapped[str] = mapped_column(String(255))
    language: Mapped[str] = mapped_column(String(8), default="en")
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)

class Patient(Base):
    __tablename__ = "patients"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(120))
    birth_year: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    language: Mapped[str] = mapped_column(String(8), default="en")
    consent: Mapped[bool] = mapped_column(Boolean, default=False)
    caregiver_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    account_id: Mapped[Optional[int]] = mapped_column(ForeignKey("users.id"), unique=True, nullable=True)

class PatientClaim(Base):
    __tablename__ = "patient_claims"
    id: Mapped[int] = mapped_column(primary_key=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patients.id"), index=True)
    code_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    used_at: Mapped[Optional[datetime]] = mapped_column(DateTime, nullable=True)

class SessionRecord(Base):
    __tablename__ = "game_sessions"
    id: Mapped[int] = mapped_column(primary_key=True)
    client_id: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patients.id"), index=True)
    game: Mapped[str] = mapped_column(String(40))
    accuracy: Mapped[float] = mapped_column(Float)
    response_time: Mapped[float] = mapped_column(Float)
    error_rate: Mapped[float] = mapped_column(Float)
    level: Mapped[int] = mapped_column(Integer)
    score: Mapped[float] = mapped_column(Float)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)

class Reminder(Base):
    __tablename__ = "reminders"
    id: Mapped[int] = mapped_column(primary_key=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patients.id"), index=True)
    title: Mapped[str] = mapped_column(String(160))
    kind: Mapped[str] = mapped_column(String(24))
    due_at: Mapped[datetime] = mapped_column(DateTime)
    recurrence: Mapped[str] = mapped_column(String(24), default="once")
    status: Mapped[str] = mapped_column(String(20), default="pending")

class Alert(Base):
    __tablename__ = "alerts"
    id: Mapped[int] = mapped_column(primary_key=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patients.id"), index=True)
    reminder_id: Mapped[Optional[int]] = mapped_column(ForeignKey("reminders.id"), unique=True, nullable=True)
    message: Mapped[str] = mapped_column(String(240))
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)
    acknowledged: Mapped[bool] = mapped_column(Boolean, default=False)

def db():
    with SessionLocal() as session: yield session

def token_for(user: User):
    now = datetime.now(timezone.utc)
    return jwt.encode({"sub": str(user.id), "role": user.role, "iat": now, "exp": now + timedelta(minutes=int(os.getenv("ACCESS_TOKEN_MINUTES", "60")))}, SECRET, algorithm="HS256")

def current_user(token: str = Depends(oauth), s: Session = Depends(db)) -> User:
    try: uid = int(jwt.decode(token, SECRET, algorithms=["HS256"])["sub"])
    except (JWTError, KeyError, ValueError): raise HTTPException(401, "Invalid or expired token")
    user = s.get(User, uid)
    if not user: raise HTTPException(401, "Account no longer exists")
    return user

def require(user: User, *roles: str):
    if user.role not in roles: raise HTTPException(403, "Insufficient role")

def patient_access(pid: int, user: User, s: Session) -> Patient:
    patient = s.get(Patient, pid)
    if patient is None: raise HTTPException(404, "Patient not found")
    allowed = (user.role == "caregiver" and patient.caregiver_id == user.id) or (user.role == "patient" and patient.account_id == user.id)
    if not allowed: raise HTTPException(403, "Patient access denied")
    return patient

class Register(BaseModel):
    email: str; name: str; password: str = Field(min_length=10); role: str = "caregiver"
class Login(BaseModel): email: str; password: str
class PatientIn(BaseModel): name: str; birth_year: Optional[int] = None; language: str = "en"; consent: bool
class PatientClaimIn(BaseModel): code: str; email: str; name: str; password: str = Field(min_length=10)
class PatientUpdate(BaseModel): name: Optional[str] = None; birth_year: Optional[int] = None; language: Optional[str] = None
class ConsentUpdate(BaseModel): consent: bool
class GameIn(BaseModel): client_id: str; game: str; accuracy: float = Field(ge=0, le=1); response_time: float = Field(ge=0, le=1); error_rate: float = Field(ge=0, le=1); level: int = Field(ge=1, le=10)
class ReminderIn(BaseModel): title: str; kind: str; due_at: datetime; recurrence: str = "once"

@app.get("/health")
def health(): return {"status": "ok", "medical_notice": "Engagement support only; not for diagnosis or treatment."}

@app.post("/auth/register", status_code=201)
def register(body: Register, s: Session = Depends(db)):
    # Self-service registration must not let a caller grant themselves elevated access.
    if body.role != "caregiver": raise HTTPException(422, "Self-registration is limited to caregiver accounts")
    email = body.email.lower().strip()
    if s.scalar(select(User).where(User.email == email)): raise HTTPException(409, "Email already registered")
    user = User(email=email, name=body.name.strip(), role=body.role, password_hash=passwords.hash(body.password))
    s.add(user); s.commit(); s.refresh(user)
    return {"id": user.id, "email": user.email, "role": user.role}

@app.post("/auth/login")
def login(body: Login, s: Session = Depends(db)):
    user = s.scalar(select(User).where(User.email == body.email.lower().strip()))
    if not user or not passwords.verify(body.password, user.password_hash): raise HTTPException(401, "Invalid email or password")
    return {"access_token": token_for(user), "token_type": "bearer", "role": user.role}

@app.get("/me")
def me(user: User = Depends(current_user)): return {"id": user.id, "name": user.name, "role": user.role, "language": user.language}

@app.post("/patients", status_code=201)
def create_patient(body: PatientIn, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    p = Patient(**body.model_dump(), caregiver_id=user.id); s.add(p); s.commit(); s.refresh(p)
    return {"id": p.id, "name": p.name, "language": p.language, "consent": p.consent}

@app.get("/patients")
def patients(user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    return [{"id": p.id, "name": p.name, "language": p.language} for p in s.scalars(select(Patient).where(Patient.caregiver_id == user.id))]

@app.patch("/patients/{pid}")
def update_patient(pid: int, body: PatientUpdate, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    p = patient_access(pid, user, s)
    changes = body.model_dump(exclude_unset=True)
    if "language" in changes and changes["language"] not in ("en", "hi"): raise HTTPException(422, "Supported interface languages are en and hi")
    for key, value in changes.items(): setattr(p, key, value)
    s.commit(); return {"id": p.id, "name": p.name, "language": p.language, "consent": p.consent}

@app.patch("/patients/{pid}/consent")
def update_consent(pid: int, body: ConsentUpdate, user: User = Depends(current_user), s: Session = Depends(db)):
    p = patient_access(pid, user, s)
    p.consent = body.consent; s.commit()
    return {"patient_id": p.id, "consent": p.consent}

@app.get("/my/patient")
def my_patient(user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "patient")
    p = s.scalar(select(Patient).where(Patient.account_id == user.id))
    if p is None: raise HTTPException(404, "Patient profile is not linked")
    return {"id": p.id, "name": p.name, "language": p.language}

@app.post("/patients/{pid}/claim-code")
def create_claim_code(pid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    p = patient_access(pid, user, s)
    if p.account_id is not None: raise HTTPException(409, "Patient account is already linked")
    if not p.consent: raise HTTPException(409, "Patient or guardian consent must be confirmed before account linking")
    now = datetime.utcnow()
    for old in s.scalars(select(PatientClaim).where(PatientClaim.patient_id == pid, PatientClaim.used_at.is_(None))): old.used_at = now
    code = secrets.token_urlsafe(9)
    claim = PatientClaim(patient_id=pid, code_hash=hashlib.sha256(code.encode()).hexdigest(), expires_at=datetime.utcnow() + timedelta(hours=24))
    s.add(claim); s.commit()
    return {"claim_code": code, "expires_at": claim.expires_at.isoformat(), "notice": "Share this one-time code directly with the patient. It expires in 24 hours."}

@app.post("/patients/claim", status_code=201)
def claim_patient(body: PatientClaimIn, s: Session = Depends(db)):
    code_hash = hashlib.sha256(body.code.strip().encode()).hexdigest()
    claim = s.scalar(select(PatientClaim).where(PatientClaim.code_hash == code_hash, PatientClaim.used_at.is_(None)))
    if claim is None or claim.expires_at < datetime.utcnow(): raise HTTPException(400, "Claim code is invalid or expired")
    email = body.email.lower().strip()
    if s.scalar(select(User).where(User.email == email)): raise HTTPException(409, "Email already registered")
    p = s.get(Patient, claim.patient_id)
    account = User(email=email, name=body.name.strip(), role="patient", password_hash=passwords.hash(body.password), language=p.language)
    s.add(account); s.flush(); p.account_id = account.id; claim.used_at = datetime.utcnow(); s.commit()
    return {"access_token": token_for(account), "token_type": "bearer", "role": "patient", "patient_id": p.id}

@app.post("/patients/{pid}/sessions", status_code=201)
def save_session(pid: int, body: GameIn, user: User = Depends(current_user), s: Session = Depends(db)):
    patient_access(pid, user, s)
    old = s.scalar(select(SessionRecord).where(SessionRecord.client_id == body.client_id))
    if old:
        if old.patient_id != pid: raise HTTPException(409, "Client session ID already belongs to another patient")
        return {"id": old.id, "score": old.score, "next_level": old.level, "duplicate": True}
    previous = s.scalars(select(SessionRecord).where(SessionRecord.patient_id == pid, SessionRecord.game == body.game).order_by(SessionRecord.created_at.desc()).limit(1)).first()
    score = performance_score(body.accuracy, body.response_time, body.error_rate)
    level = next_level(score, previous.score if previous else None, body.level)
    row = SessionRecord(client_id=body.client_id, patient_id=pid, game=body.game, accuracy=body.accuracy, response_time=body.response_time, error_rate=body.error_rate, level=level, score=score)
    s.add(row); s.commit(); s.refresh(row)
    return {"id": row.id, "score": round(score, 3), "next_level": level, "medical_notice": "Activity score is not a clinical assessment."}

@app.get("/patients/{pid}/analytics")
def analytics(pid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    patient_access(pid, user, s)
    rows = list(s.scalars(select(SessionRecord).where(SessionRecord.patient_id == pid).order_by(SessionRecord.created_at.desc()).limit(100)))
    return {"sessions": len(rows), "average_score": round(sum(r.score for r in rows)/len(rows), 3) if rows else None, "trend": [{"date": r.created_at.isoformat(), "game": r.game, "score": round(r.score, 3)} for r in reversed(rows)], "notice": "Engagement observations only; not diagnostic."}

@app.post("/patients/{pid}/reminders", status_code=201)
def create_reminder(pid: int, body: ReminderIn, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver"); patient_access(pid, user, s)
    if body.kind not in ("medicine", "hydration", "activity", "appointment"): raise HTTPException(422, "Unsupported reminder type")
    row = Reminder(patient_id=pid, **body.model_dump()); s.add(row); s.commit(); s.refresh(row)
    return {"id": row.id, "status": row.status, "due_at": row.due_at.isoformat()}

@app.get("/patients/{pid}/reminders")
def reminders(pid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    patient_access(pid, user, s)
    return [{"id": r.id, "title": r.title, "kind": r.kind, "due_at": r.due_at.isoformat(), "status": r.status} for r in s.scalars(select(Reminder).where(Reminder.patient_id == pid))]

@app.patch("/reminders/{rid}/complete")
def complete_reminder(rid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    r = s.get(Reminder, rid)
    if not r: raise HTTPException(404, "Reminder not found")
    patient_access(r.patient_id, user, s); r.status = "completed"; s.commit(); return {"id": r.id, "status": r.status}

@app.get("/patients/{pid}/alerts")
def alerts(pid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    patient_access(pid, user, s)
    now = datetime.utcnow()
    overdue = s.scalars(select(Reminder).where(Reminder.patient_id == pid, Reminder.status == "pending", Reminder.due_at < now)).all()
    for reminder in overdue:
        reminder.status = "missed"
        s.add(Alert(patient_id=pid, reminder_id=reminder.id, message=f"Reminder missed: {reminder.title}"))
    if overdue: s.commit()
    return [{"id": a.id, "message": a.message, "created_at": a.created_at.isoformat(), "acknowledged": a.acknowledged} for a in s.scalars(select(Alert).where(Alert.patient_id == pid))]

@app.put("/reminders/{rid}")
def update_reminder(rid: int, body: ReminderIn, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    reminder = s.get(Reminder, rid)
    if reminder is None: raise HTTPException(404, "Reminder not found")
    patient_access(reminder.patient_id, user, s)
    if body.kind not in ("medicine", "hydration", "activity", "appointment"): raise HTTPException(422, "Unsupported reminder type")
    for key, value in body.model_dump().items(): setattr(reminder, key, value)
    reminder.status = "pending"; s.commit()
    return {"id": reminder.id, "status": reminder.status}

@app.delete("/reminders/{rid}", status_code=204)
def delete_reminder(rid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    require(user, "caregiver")
    reminder = s.get(Reminder, rid)
    if reminder is None: raise HTTPException(404, "Reminder not found")
    patient_access(reminder.patient_id, user, s); s.delete(reminder); s.commit()

@app.patch("/alerts/{aid}/acknowledge")
def acknowledge_alert(aid: int, user: User = Depends(current_user), s: Session = Depends(db)):
    alert = s.get(Alert, aid)
    if alert is None: raise HTTPException(404, "Alert not found")
    patient_access(alert.patient_id, user, s); alert.acknowledged = True; s.commit()
    return {"id": alert.id, "acknowledged": alert.acknowledged}
