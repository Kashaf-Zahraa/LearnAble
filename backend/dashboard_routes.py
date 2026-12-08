"""Parent and teacher dashboards, with explicit learner-consented linking."""
from datetime import datetime, timedelta, timezone
import hashlib
import secrets

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from database import get_db
from models import User
from security import current_user

router = APIRouter(prefix="/dashboard", tags=["Parent and Teacher Dashboards"])


def _require_adult(user: User) -> str:
    if user.role not in ("parent", "teacher"):
        raise HTTPException(status_code=403, detail="Parent or teacher account required")
    return user.role


@router.get("/overview")
def dashboard_overview(user: User = Depends(current_user), db: Session = Depends(get_db)):
    role = _require_adult(user)
    rows = db.execute(text("""
        SELECT l.user_id AS learner_id, u.name AS account_name, u.email,
               l.nickname, l.age, l.grade, l.avatar_path,
               ap.profile_type,
               COALESCE(q.total_attempts, 0) AS total_attempts,
               COALESCE(q.correct_attempts, 0) AS correct_attempts,
               COALESCE(q.response_seconds, 0) AS response_seconds,
               CASE WHEN COALESCE(q.total_attempts, 0) = 0 THEN NULL
                    ELSE ROUND(100.0 * q.correct_attempts / q.total_attempts, 1) END AS accuracy
        FROM learner_adult_links link
        JOIN learners l ON l.user_id = link.learner_id
        JOIN users u ON u.id = l.user_id
        LEFT JOIN accessibility_profiles ap ON ap.learner_id = l.user_id
        LEFT JOIN (
            SELECT qa.learner_id,
                   COUNT(*) AS total_attempts,
                   COUNT(*) FILTER (WHERE qa.is_correct) AS correct_attempts,
                   COALESCE(SUM(qa.response_time_seconds), 0) AS response_seconds
            FROM quiz_attempts qa
            GROUP BY qa.learner_id
        ) q ON q.learner_id = l.user_id
        WHERE link.adult_user_id = :adult_id
          AND link.adult_role = :role
          AND link.status = 'active'
        ORDER BY COALESCE(l.nickname, u.name), u.name
    """), {"adult_id": user.id, "role": role}).mappings().all()

    learners = []
    for row in rows:
        subjects = db.execute(text("""
            SELECT s.subject_name,
                   COUNT(qa.question_id) AS attempts,
                   COUNT(*) FILTER (WHERE qa.question_id IS NOT NULL AND qa.is_correct) AS correct,
                   CASE WHEN COUNT(qa.question_id) = 0 THEN NULL
                        ELSE ROUND(100.0 * COUNT(*) FILTER (WHERE qa.question_id IS NOT NULL AND qa.is_correct)
                                   / COUNT(qa.question_id), 1) END AS accuracy
            FROM learner_subjects ls
            JOIN subjects s ON s.subject_id = ls.subject_id
            LEFT JOIN questions q ON q.subject_id = s.subject_id
            LEFT JOIN quiz_attempts qa
                   ON qa.question_id = q.question_id AND qa.learner_id = ls.learner_id
            WHERE ls.learner_id = :learner_id
            GROUP BY s.subject_id, s.subject_name
            ORDER BY s.subject_name
        """), {"learner_id": row["learner_id"]}).mappings().all()
        learners.append({
            "learner_id": str(row["learner_id"]),
            "name": row["nickname"] or row["account_name"],
            "email": row["email"],
            "age": row["age"],
            "grade": row["grade"],
            "avatar": row["avatar_path"],
            "accessibility_profile": row["profile_type"],
            "quiz_attempts": int(row["total_attempts"]),
            "correct_attempts": int(row["correct_attempts"]),
            "accuracy_percent": float(row["accuracy"]) if row["accuracy"] is not None else None,
            "quiz_response_seconds": int(row["response_seconds"]),
            "subjects": [dict(s) for s in subjects],
        })

    total_attempts = sum(x["quiz_attempts"] for x in learners)
    correct = sum(x["correct_attempts"] for x in learners)
    return {
        "role": role,
        "adult_name": user.name,
        "linked_learner_count": len(learners),
        "total_quiz_attempts": total_attempts,
        "overall_accuracy_percent": round(100 * correct / total_attempts, 1) if total_attempts else None,
        "learners": learners,
        "data_notes": [
            "Accuracy and response time are calculated from saved quiz answers.",
            "Lesson completion and total study duration are not currently tracked by this backend.",
            "Topic mastery is not reported until topic-level assessment data is available."
        ],
    }


class InviteIn(BaseModel):
    expires_in_hours: int = Field(default=48, ge=1, le=168)


@router.post("/invites")
def create_invite(data: InviteIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    role = _require_adult(user)
    code = secrets.token_urlsafe(8).replace("-", "").replace("_", "")[:10].upper()
    digest = hashlib.sha256(code.encode("utf-8")).hexdigest()
    expires = datetime.now(timezone.utc) + timedelta(hours=data.expires_in_hours)
    db.execute(text("""
        INSERT INTO learner_link_invites (code_hash, created_by, created_for_role, expires_at)
        VALUES (:hash, :creator, :role, :expires)
    """), {"hash": digest, "creator": user.id, "role": role, "expires": expires})
    db.commit()
    return {"code": code, "expires_at": expires.isoformat(), "expires_in_hours": data.expires_in_hours,
            "instruction": "Share this one-time code with the learner. The learner must redeem it while signed in to their own LearnAble account."}


class RedeemInviteIn(BaseModel):
    code: str = Field(min_length=8, max_length=20)


@router.post("/redeem-invite")
def redeem_invite(data: RedeemInviteIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if user.role != "learner":
        raise HTTPException(status_code=403, detail="Only a learner can redeem a linking code")
    code_hash = hashlib.sha256(data.code.strip().upper().encode("utf-8")).hexdigest()
    invite = db.execute(text("""
        SELECT id, created_by, created_for_role
        FROM learner_link_invites
        WHERE code_hash = :hash AND redeemed_at IS NULL AND expires_at > NOW()
        FOR UPDATE
    """), {"hash": code_hash}).mappings().first()
    if not invite:
        raise HTTPException(status_code=400, detail="This code is invalid, expired, or already used")
    db.execute(text("""
        INSERT INTO learner_adult_links (learner_id, adult_user_id, adult_role)
        VALUES (:learner, :adult, :role)
        ON CONFLICT (learner_id, adult_user_id, adult_role)
        DO UPDATE SET status = 'active'
    """), {"learner": user.id, "adult": invite["created_by"], "role": invite["created_for_role"]})
    db.execute(text("""
        UPDATE learner_link_invites
        SET redeemed_at = NOW(), redeemed_by = :learner
        WHERE id = :id
    """), {"learner": user.id, "id": invite["id"]})
    db.commit()
    return {"linked": True, "adult_role": invite["created_for_role"]}
