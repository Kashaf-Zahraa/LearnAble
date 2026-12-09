"""Shared access validation for LearnAble educational content."""

from uuid import UUID

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from models import User, Learner, LearnerSubject


def require_learning_user(
        user: User,
        db: Session,
) -> Learner:
    """Allow only registered learners."""

    if user.role != "learner":
        raise HTTPException(
            status_code=403,
            detail="Only learners can access learning content.",
        )

    learner = db.get(Learner, user.id)

    if learner is None:
        raise HTTPException(
            status_code=404,
            detail="Learner profile not found.",
        )

    return learner


def require_subject_access(
        db: Session,
        learner_id: UUID,
        subject_id: str,
) -> None:
    """Check whether the learner has selected the subject."""

    subject = db.get(
        LearnerSubject,
        (learner_id, subject_id),
    )

    if subject is None:
        raise HTTPException(
            status_code=403,
            detail="This subject is not selected by the learner.",
        )


def require_grade_access(
        db: Session,
        learner_id: UUID,
        course_grade: str | None,
) -> None:
    """Grade-specific content is only for learners of that grade."""

    if course_grade is None:
        return

    learner = db.get(Learner, learner_id)

    if learner is None or learner.grade != course_grade:
        raise HTTPException(
            status_code=403,
            detail="This content is not available for your grade.",
        )


def require_chapter_access(
        db: Session,
        learner_id: UUID,
        chapter_id: UUID,
) -> dict:
    """Validate access to a selected chapter."""

    chapter = db.execute(
        text("""
            SELECT
                ch.id,
                ch.title,
                t.id AS topic_id,
                t.title AS topic_title,
                c.id AS course_id,
                c.title AS course_title,
                c.subject_id,
                c.grade AS course_grade
            FROM chapters ch
            JOIN topics t ON t.id = ch.topic_id
            JOIN courses c ON c.id = t.course_id
            WHERE ch.id = :chapter_id
        """),
        {"chapter_id": chapter_id},
    ).mappings().first()

    if chapter is None:
        raise HTTPException(
            status_code=404,
            detail="Chapter not found.",
        )

    require_subject_access(
        db,
        learner_id,
        chapter["subject_id"],
    )

    require_grade_access(
        db,
        learner_id,
        chapter["course_grade"],
    )

    return dict(chapter)


def require_lesson_access(
        db: Session,
        learner_id: UUID,
        lesson_id: UUID,
) -> dict:
    """Validate access to a selected lesson."""

    lesson = db.execute(
        text("""
            SELECT
                l.id,
                l.title,
                l.canonical_content,
                ch.id AS chapter_id,
                ch.title AS chapter_title,
                t.id AS topic_id,
                t.title AS topic_title,
                c.id AS course_id,
                c.title AS course_title,
                c.subject_id,
                c.grade AS course_grade
            FROM lessons l
            JOIN chapters ch ON ch.id = l.chapter_id
            JOIN topics t ON t.id = ch.topic_id
            JOIN courses c ON c.id = t.course_id
            WHERE l.id = :lesson_id
        """),
        {"lesson_id": lesson_id},
    ).mappings().first()

    if lesson is None:
        raise HTTPException(
            status_code=404,
            detail="Lesson not found.",
        )

    require_subject_access(
        db,
        learner_id,
        lesson["subject_id"],
    )

    require_grade_access(
        db,
        learner_id,
        lesson["course_grade"],
    )

    return dict(lesson)