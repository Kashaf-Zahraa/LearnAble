from typing import Literal, Optional, List
from uuid import UUID
from progress_routes import router as progress_router

from fastapi import FastAPI, Depends, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from database import get_db
from models import (
    User, Admin, Parent, Teacher, Learner,
    AccessibilityProfile, LearnerPreferences, LearnerSubject,
)
from security import verified_token, current_user
from lesson_routes import router as lesson_router
from rag.routes import router as ai_router
from dashboard_routes import router as dashboard_router
from learning_access import require_lesson_access

app = FastAPI(title="LearnAble API")
app.include_router(lesson_router)
app.include_router(ai_router)
app.include_router(dashboard_router)
app.include_router(progress_router)

# Necessary for web, not needed for ANdroid
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["*"],
)

ROLE_TABLES = {"admin": Admin, "learner": Learner, "parent": Parent, "teacher": Teacher}


class SyncIn(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    role: Literal["learner", "parent", "teacher"] = "learner"


class ProfileIn(BaseModel):
    nickname: str = Field(min_length=1, max_length=60)
    age: int = Field(ge=1, le=120)
    grade: str = Field(max_length=30)
    avatar: str = Field(max_length=200)
    learnerType: Optional[str] = Field(default=None, max_length=30)
    accessibilityProfile: Optional[str] = Field(default=None, max_length=30)


class PrefsIn(BaseModel):
    textSize: str = "Medium"
    contrast: str = "Normal"
    narration: bool = False
    captions: str = "With sound"
    signLanguage: str = "Off"
    reducedMotion: bool = False
    pace: str = "Normal"
    simplified: str = "Off"
    focusTimer: str = "Off"


class SubjectsIn(BaseModel):
    subjects: List[str] = Field(max_length=20)


class QuizAnswerIn(BaseModel):
    question_id: UUID
    selected_answer: str = Field(min_length=1, max_length=500)
    response_time_seconds: int = Field(default=0, ge=0, le=3600)


def user_json(u: User) -> dict:
    return {"id": str(u.id), "name": u.name, "email": u.email, "role": u.role}


def get_learner(user: User, db: Session) -> Learner:
    learner = db.get(Learner, user.id)
    if not learner:
        learner = Learner(user_id=user.id)
        db.add(learner)
        db.commit()
    return learner


@app.get("/")
def root():
    return {"message": "LearnAble backend chal raha hai"}


@app.get("/health/db")
def health_db(db: Session = Depends(get_db)):
    count = db.execute(
        text("SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public'")
    ).scalar()
    return {"database": "connected", "tables": count}


@app.post("/users/sync")
def sync_user(data: SyncIn, decoded: dict = Depends(verified_token), db: Session = Depends(get_db)):
    uid = decoded["uid"]
    email = (decoded.get("email") or "").lower()
    if not email:
        raise HTTPException(status_code=400, detail="Firebase account has no email")
    user = db.query(User).filter(User.firebase_uid == uid).first()
    if user:
        return user_json(user)
    user = db.query(User).filter(User.email == email).first()
    if user:
        user.firebase_uid = uid
        db.commit()
        return user_json(user)
    user = User(name=data.name, email=email, firebase_uid=uid, role=data.role)
    db.add(user)
    db.flush()
    db.add(ROLE_TABLES[data.role](user_id=user.id))
    db.commit()
    return user_json(user)


@app.get("/users/me")
def me(user: User = Depends(current_user)):
    return user_json(user)


@app.get("/learners/me/profile")
def get_profile(user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    acc = db.query(AccessibilityProfile).filter(AccessibilityProfile.learner_id == learner.user_id).first()
    return {
        "nickname": learner.nickname,
        "age": learner.age,
        "grade": learner.grade,
        "avatar": learner.avatar_path,
        "learnerType": learner.learner_type,
        "accessibilityProfile": acc.profile_type if acc else None,
    }


@app.put("/learners/me/profile")
def put_profile(data: ProfileIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    learner.nickname = data.nickname
    learner.age = data.age
    learner.grade = data.grade
    learner.avatar_path = data.avatar
    learner.learner_type = data.learnerType
    if data.accessibilityProfile:
        acc = db.query(AccessibilityProfile).filter(AccessibilityProfile.learner_id == learner.user_id).first()
        if acc:
            acc.profile_type = data.accessibilityProfile
        else:
            db.add(AccessibilityProfile(learner_id=learner.user_id, profile_type=data.accessibilityProfile))
    db.commit()
    return {"saved": True}


@app.get("/learners/me/preferences")
def get_prefs(user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    row = db.get(LearnerPreferences, learner.user_id)
    if not row:
        return PrefsIn().model_dump()
    return {
        "textSize": row.text_size,
        "contrast": row.contrast,
        "narration": row.narration,
        "captions": row.captions,
        "signLanguage": row.sign_language,
        "reducedMotion": row.reduced_motion,
        "pace": row.pace,
        "simplified": row.simplified,
        "focusTimer": row.focus_timer,
    }


@app.put("/learners/me/preferences")
def put_prefs(data: PrefsIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    row = db.get(LearnerPreferences, learner.user_id)
    if not row:
        row = LearnerPreferences(learner_id=learner.user_id)
        db.add(row)
    row.text_size = data.textSize
    row.contrast = data.contrast
    row.narration = data.narration
    row.captions = data.captions
    row.sign_language = data.signLanguage
    row.reduced_motion = data.reducedMotion
    row.pace = data.pace
    row.simplified = data.simplified
    row.focus_timer = data.focusTimer
    db.commit()
    return {"saved": True}


@app.get("/learners/me/subjects")
def get_subjects(user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    rows = db.query(LearnerSubject).filter(LearnerSubject.learner_id == learner.user_id).all()
    return {"subjects": [r.subject_id for r in rows]}


@app.put("/learners/me/subjects")
def put_subjects(data: SubjectsIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    learner = get_learner(user, db)
    ids = {sid[:30] for sid in data.subjects}

    # Sirf wohi subjects jo subjects table mein hain
    valid = {r[0] for r in db.execute(text("SELECT subject_id FROM subjects"))}
    unknown = ids - valid
    if unknown:
        raise HTTPException(status_code=400, detail=f"Unknown subject: {sorted(unknown)}")

    # Sirf wohi subjects jo learner ke grade ke courses mein hain
    # (grade abhi set nahi hui to purana behaviour, taake profile flow na tute)
    if learner.grade:
        grade_subjects = {
            r[0]
            for r in db.execute(
                text("SELECT DISTINCT subject_id FROM courses WHERE grade = :g"),
                {"g": learner.grade},
            )
        }
        not_for_grade = ids - grade_subjects
        if not_for_grade:
            raise HTTPException(
                status_code=400,
                detail=f"Subject not available for {learner.grade}: {sorted(not_for_grade)}",
            )

    db.query(LearnerSubject).filter(LearnerSubject.learner_id == learner.user_id).delete()
    for sid in ids:
        db.add(LearnerSubject(learner_id=learner.user_id, subject_id=sid))
        # Quiz ke liye har subject ki Elo rating row (pehli dafa 1200)
        db.execute(
            text(
                "INSERT INTO learner_elo (learner_id, subject_id) "
                "VALUES (:l, :s) ON CONFLICT DO NOTHING"
            ),
            {"l": learner.user_id, "s": sid},
        )
    db.commit()
    return {"saved": True}


# ============================================================
# QUIZ + ELO (Wasara/Eman ka kaam, ab Firebase login ke saath)
# Learner ki pehchan token se aati hai, URL se nahi.
# ============================================================

ELO_START = 1200
ELO_K = 32


def require_learner(user: User, db: Session) -> Learner:
    if user.role != "learner":
        raise HTTPException(status_code=403, detail="Only learners can take quizzes")
    return get_learner(user, db)


@app.get("/quiz/questions")
def get_quiz_questions(
        subject_name: str,
        lesson_id: Optional[UUID] = None,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    learner = require_learner(user, db)
    try:
        subject = db.execute(
            text("SELECT subject_id FROM subjects WHERE lower(subject_name) = lower(:n)"),
            {"n": subject_name.strip()},
        ).first()
        if subject is None:
            raise HTTPException(status_code=404, detail="Subject not found")
        subject_id = subject[0]

        enrolled = db.execute(
            text("SELECT 1 FROM learner_subjects WHERE learner_id = :l AND subject_id = :s"),
            {"l": learner.user_id, "s": subject_id},
        ).first()
        if enrolled is None:
            raise HTTPException(status_code=403, detail="Learner is not enrolled in this subject")

        if lesson_id is not None:
            lesson = require_lesson_access(db, learner.user_id, lesson_id)
            if lesson["subject_id"] != subject_id:
                raise HTTPException(
                    status_code=400,
                    detail="Lesson does not belong to this subject",
                )

        db.execute(
            text(
                "INSERT INTO learner_elo (learner_id, subject_id) "
                "VALUES (:l, :s) ON CONFLICT DO NOTHING"
            ),
            {"l": learner.user_id, "s": subject_id},
        )
        db.commit()

        rating = float(
            db.execute(
                text("SELECT rating FROM learner_elo WHERE learner_id = :l AND subject_id = :s"),
                {"l": learner.user_id, "s": subject_id},
            ).scalar()
        )

        grade = learner.grade or ""
        rows = db.execute(
            text(
                """
                SELECT q.question_id, q.question_text, q.question_type, q.options
                FROM questions q
                LEFT JOIN question_elo qe ON qe.question_id = q.question_id
                WHERE q.subject_id = :s
                  AND q.grade = :g
                  AND q.is_active = TRUE
                  AND (CAST(:lesson_id AS UUID) IS NULL
                       OR q.lesson_id = CAST(:lesson_id AS UUID))
                ORDER BY
                    CASE WHEN EXISTS (
                        SELECT 1 FROM quiz_attempts qa
                        WHERE qa.learner_id = :l AND qa.question_id = q.question_id
                    ) THEN 1 ELSE 0 END ASC,
                    ABS(COALESCE(qe.rating, :start) - :r) ASC,
                    q.created_at ASC
                """
            ),
            {"s": subject_id, "g": grade, "l": learner.user_id, "r": rating,
             "start": ELO_START, "lesson_id": str(lesson_id) if lesson_id is not None else None},
        ).all()
    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(status_code=503, detail="Unable to retrieve quiz questions")

    return {
        "grade": grade,
        "subject": subject_name,
        "lesson_id": str(lesson_id) if lesson_id is not None else None,
        "learner_elo": rating,
        "total_questions": len(rows),
        "questions": [
            {
                "question_id": str(r[0]),
                "question_text": r[1],
                "question_type": r[2],
                "options": r[3],
            }
            for r in rows
        ],
    }


@app.post("/quiz/submit")
def submit_quiz_answer(
        answer: QuizAnswerIn,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    learner = require_learner(user, db)
    try:
        question = db.execute(
            text(
                "SELECT subject_id, correct_answer, explanation "
                "FROM questions WHERE question_id = :q AND is_active = TRUE"
            ),
            {"q": answer.question_id},
        ).first()
        if question is None:
            raise HTTPException(status_code=404, detail="Question not found")
        subject_id, correct_answer, explanation = question

        enrolled = db.execute(
            text("SELECT 1 FROM learner_subjects WHERE learner_id = :l AND subject_id = :s"),
            {"l": learner.user_id, "s": subject_id},
        ).first()
        if enrolled is None:
            raise HTTPException(status_code=403, detail="Learner is not enrolled in this subject")

        # Rating rows ensure karo, phir lock karke parho
        db.execute(
            text("INSERT INTO question_elo (question_id) VALUES (:q) ON CONFLICT DO NOTHING"),
            {"q": answer.question_id},
        )
        db.execute(
            text(
                "INSERT INTO learner_elo (learner_id, subject_id) "
                "VALUES (:l, :s) ON CONFLICT DO NOTHING"
            ),
            {"l": learner.user_id, "s": subject_id},
        )
        question_elo = float(
            db.execute(
                text("SELECT rating FROM question_elo WHERE question_id = :q FOR UPDATE"),
                {"q": answer.question_id},
            ).scalar()
        )
        learner_elo = float(
            db.execute(
                text(
                    "SELECT rating FROM learner_elo "
                    "WHERE learner_id = :l AND subject_id = :s FOR UPDATE"
                ),
                {"l": learner.user_id, "s": subject_id},
            ).scalar()
        )

        is_correct = (
                answer.selected_answer.strip().casefold()
                == correct_answer.strip().casefold()
        )

        expected = 1 / (1 + 10 ** ((question_elo - learner_elo) / 400))
        actual = 1 if is_correct else 0
        new_learner_elo = learner_elo + ELO_K * (actual - expected)
        new_question_elo = question_elo - ELO_K * (actual - expected)

        db.execute(
            text(
                """
                INSERT INTO quiz_attempts (
                    learner_id, question_id, selected_answer, is_correct,
                    response_time_seconds, predicted_probability,
                    learner_elo_before, question_elo_before
                ) VALUES (:l, :q, :a, :c, :t, :p, :le, :qe)
                """
            ),
            {
                "l": learner.user_id,
                "q": answer.question_id,
                "a": answer.selected_answer,
                "c": is_correct,
                "t": answer.response_time_seconds,
                "p": expected,
                "le": learner_elo,
                "qe": question_elo,
            },
        )
        db.execute(
            text(
                "UPDATE learner_elo SET rating = :r, total_attempts = total_attempts + 1, "
                "updated_at = CURRENT_TIMESTAMP WHERE learner_id = :l AND subject_id = :s"
            ),
            {"r": new_learner_elo, "l": learner.user_id, "s": subject_id},
        )
        db.execute(
            text(
                "UPDATE question_elo SET rating = :r, total_attempts = total_attempts + 1, "
                "updated_at = CURRENT_TIMESTAMP WHERE question_id = :q"
            ),
            {"r": new_question_elo, "q": answer.question_id},
        )
        db.commit()
    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(status_code=503, detail="Unable to submit quiz answer")

    return {
        "is_correct": is_correct,
        "correct_answer": correct_answer,
        "explanation": explanation,
        "elo_probability": round(expected, 4),
        "previous_learner_elo": round(learner_elo, 2),
        "new_learner_elo": round(new_learner_elo, 2),
        "new_question_elo": round(new_question_elo, 2),
    }
