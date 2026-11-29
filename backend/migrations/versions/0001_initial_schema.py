"""Initial Smriti Sathi tables."""
from alembic import op
import sqlalchemy as sa

revision = "0001_initial"
down_revision = None
branch_labels = None
depends_on = None

def upgrade():
    op.create_table("users",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("email", sa.String(254), nullable=False),
        sa.Column("name", sa.String(120), nullable=False), sa.Column("role", sa.String(20), nullable=False),
        sa.Column("password_hash", sa.String(255), nullable=False), sa.Column("language", sa.String(8), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False), sa.UniqueConstraint("email"))
    op.create_index("ix_users_email", "users", ["email"], unique=True)
    op.create_table("patients",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("name", sa.String(120), nullable=False),
        sa.Column("birth_year", sa.Integer(), nullable=True), sa.Column("language", sa.String(8), nullable=False),
        sa.Column("consent", sa.Boolean(), nullable=False), sa.Column("caregiver_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("account_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=True, unique=True))
    op.create_index("ix_patients_caregiver_id", "patients", ["caregiver_id"])
    op.create_table("patient_claims",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("patient_id", sa.Integer(), sa.ForeignKey("patients.id"), nullable=False),
        sa.Column("code_hash", sa.String(64), nullable=False), sa.Column("expires_at", sa.DateTime(), nullable=False),
        sa.Column("used_at", sa.DateTime(), nullable=True), sa.UniqueConstraint("code_hash"))
    op.create_index("ix_patient_claims_patient_id", "patient_claims", ["patient_id"])
    op.create_table("game_sessions",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("client_id", sa.String(64), nullable=False),
        sa.Column("patient_id", sa.Integer(), sa.ForeignKey("patients.id"), nullable=False), sa.Column("game", sa.String(40), nullable=False),
        sa.Column("accuracy", sa.Float(), nullable=False), sa.Column("response_time", sa.Float(), nullable=False),
        sa.Column("error_rate", sa.Float(), nullable=False), sa.Column("level", sa.Integer(), nullable=False),
        sa.Column("score", sa.Float(), nullable=False), sa.Column("created_at", sa.DateTime(), nullable=False))
    op.create_index("ix_game_sessions_client_id", "game_sessions", ["client_id"], unique=True)
    op.create_index("ix_game_sessions_patient_id", "game_sessions", ["patient_id"])
    op.create_table("reminders",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("patient_id", sa.Integer(), sa.ForeignKey("patients.id"), nullable=False),
        sa.Column("title", sa.String(160), nullable=False), sa.Column("kind", sa.String(24), nullable=False),
        sa.Column("due_at", sa.DateTime(), nullable=False), sa.Column("recurrence", sa.String(24), nullable=False),
        sa.Column("status", sa.String(20), nullable=False))
    op.create_index("ix_reminders_patient_id", "reminders", ["patient_id"])
    op.create_table("alerts",
        sa.Column("id", sa.Integer(), primary_key=True), sa.Column("patient_id", sa.Integer(), sa.ForeignKey("patients.id"), nullable=False),
        sa.Column("reminder_id", sa.Integer(), sa.ForeignKey("reminders.id"), nullable=True), sa.Column("message", sa.String(240), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False), sa.Column("acknowledged", sa.Boolean(), nullable=False), sa.UniqueConstraint("reminder_id"))
    op.create_index("ix_alerts_patient_id", "alerts", ["patient_id"])

def downgrade():
    op.drop_table("alerts"); op.drop_index("ix_reminders_patient_id", table_name="reminders"); op.drop_table("reminders")
    op.drop_index("ix_game_sessions_patient_id", table_name="game_sessions"); op.drop_index("ix_game_sessions_client_id", table_name="game_sessions"); op.drop_table("game_sessions")
    op.drop_index("ix_patient_claims_patient_id", table_name="patient_claims"); op.drop_table("patient_claims")
    op.drop_index("ix_patients_caregiver_id", table_name="patients"); op.drop_table("patients")
    op.drop_index("ix_users_email", table_name="users"); op.drop_table("users")
