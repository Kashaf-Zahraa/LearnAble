
"""Learner progress and dashboard reward statistics."""

from datetime import datetime, timedelta
from zoneinfo import ZoneInfo
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session
from achievements import (
    calculate_longest_streak,
    sync_achievements,
)

from database import get_db
from models import User
from security import current_user
from learning_access import (
    require_learning_user,
    require_lesson_access,
)


router = APIRouter(tags=["Learner Progress"])

LESSON_STARS = 5
CORRECT_ANSWER_STARS = 1
DAILY_QUEST_TARGET = 3
TIMEZONE = "Asia/Karachi"


@router.post("/lessons/{lesson_id}/complete")
def complete_lesson(
        lesson_id: UUID,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Record a learner's first completion of a lesson."""

    learner = require_learning_user(user, db)

    lesson = require_lesson_access(
        db,
        learner.user_id,
        lesson_id,
    )

    if not (lesson["canonical_content"] or "").strip():
        raise HTTPException(
            status_code=400,
            detail="This lesson has no content.",
        )

    result = db.execute(
        text("""
            INSERT INTO progress (
                learner_id,
                lesson_id,
                status,
                completed_at
            )
            VALUES (
                :learner_id,
                :lesson_id,
                'completed',
                NOW()
            )
            ON CONFLICT (learner_id, lesson_id)
            DO UPDATE SET
                status = 'completed',
                completed_at = COALESCE(
                    progress.completed_at,
                    NOW()
                )
            WHERE progress.status <> 'completed'
            RETURNING completed_at
        """),
        {
            "learner_id": learner.user_id,
            "lesson_id": lesson_id,
        },
    ).first()

    db.commit()

    newly_completed = result is not None

    return {
        "lesson_id": str(lesson_id),
        "completed": True,
        "newly_completed": newly_completed,
        "stars_earned": LESSON_STARS if newly_completed else 0,
    }


@router.get("/learners/me/dashboard-stats")
def get_dashboard_stats(
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Calculate statistics for the authenticated learner."""

    learner = require_learning_user(user, db)

    params = {
        "learner_id": learner.user_id,
        "timezone": TIMEZONE,
    }

    today = datetime.now(ZoneInfo(TIMEZONE)).date()

    # -----------------------------------------
    # 1. Completed lessons
    # -----------------------------------------

    completed_lessons = db.execute(
        text("""
            SELECT COUNT(*)
            FROM progress
            WHERE learner_id = :learner_id
              AND status = 'completed'
        """),
        params,
    ).scalar() or 0

    # -----------------------------------------
    # 2. Unique correctly answered questions
    # -----------------------------------------

    correct_questions = db.execute(
        text("""
            SELECT COUNT(DISTINCT question_id)
            FROM quiz_attempts
            WHERE learner_id = :learner_id
              AND is_correct = TRUE
        """),
        params,
    ).scalar() or 0

    # -----------------------------------------
    # 3. Total earned stars
    # -----------------------------------------

    total_stars = (
            completed_lessons * LESSON_STARS
            + correct_questions * CORRECT_ANSWER_STARS
    )

    # -----------------------------------------
    # 4. Learning activity dates
    # -----------------------------------------

    activity_dates = db.execute(
        text("""
            SELECT DISTINCT activity_day
            FROM (
                SELECT
                    (completed_at AT TIME ZONE :timezone)::date
                    AS activity_day
                FROM progress
                WHERE learner_id = :learner_id
                  AND status = 'completed'
                  AND completed_at IS NOT NULL

                UNION

                SELECT
                    (created_at AT TIME ZONE :timezone)::date
                    AS activity_day
                FROM quiz_attempts
                WHERE learner_id = :learner_id
            ) AS activities
        """),
        params,
    ).scalars().all()

    activity_days = {
        day for day in activity_dates
        if day is not None
    }

    longest_streak = calculate_longest_streak(activity_days)

    # -----------------------------------------
    # 5. Calculate current streak
    # -----------------------------------------

    streak_days = 0
    current_day = today

    # Preserve yesterday's streak until today ends.
    if current_day not in activity_days:
        current_day -= timedelta(days=1)

    while current_day in activity_days:
        streak_days += 1
        current_day -= timedelta(days=1)

    # -----------------------------------------
    # 6. Lessons completed today
    # -----------------------------------------

    today_params = {
        **params,
        "today": today,
    }

    lessons_today = db.execute(
        text("""
            SELECT COUNT(*)
            FROM progress
            WHERE learner_id = :learner_id
              AND status = 'completed'
              AND
                (completed_at AT TIME ZONE :timezone)::date
                = :today
        """),
        today_params,
    ).scalar() or 0

    # -----------------------------------------
    # 7. Unique quiz questions attempted today
    # -----------------------------------------

    questions_today = db.execute(
        text("""
            SELECT COUNT(DISTINCT question_id)
            FROM quiz_attempts
            WHERE learner_id = :learner_id
              AND
                (created_at AT TIME ZONE :timezone)::date
                = :today
        """),
        today_params,
    ).scalar() or 0

    # -----------------------------------------
    # 8. Daily quest
    # -----------------------------------------

    daily_activities = lessons_today + questions_today

    daily_quest_completed = min(
        daily_activities,
        DAILY_QUEST_TARGET,
    )

    stats = {
        "streak_days": streak_days,
        "longest_streak": longest_streak,
        "total_stars": total_stars,
        "daily_quest_completed": daily_quest_completed,
        "daily_quest_target": DAILY_QUEST_TARGET,
        "daily_quest_achieved": (
                daily_activities >= DAILY_QUEST_TARGET
        ),
        "completed_lessons": completed_lessons,
        "correct_questions": correct_questions,
        "lessons_completed_today": lessons_today,
        "questions_attempted_today": questions_today,
    }

    achievement_data = sync_achievements(
        db=db,
        learner_id=learner.user_id,
        stats=stats,
    )

    return {
        **stats,
        **achievement_data,
    }
