"""Authenticated educational content endpoints."""

from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from database import get_db
from models import User
from security import current_user

from learning_access import (
    require_learning_user,
    require_subject_access,
    require_chapter_access,
    require_lesson_access,
)


router = APIRouter(tags=["Learning Content"])


@router.get("/learners/me/available-subjects")
def get_available_subjects(
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Subjects that have content for the learner's own grade."""
    learner = require_learning_user(user, db)

    rows = db.execute(
        text("""
            SELECT DISTINCT s.subject_id, s.subject_name
            FROM courses c
            JOIN subjects s ON s.subject_id = c.subject_id
            WHERE c.grade = :grade
            ORDER BY s.subject_name
        """),
        {"grade": learner.grade or ""},
    ).mappings().all()

    return {
        "grade": learner.grade,
        "subjects": [
            {
                "subject_id": row["subject_id"],
                "subject_name": row["subject_name"],
            }
            for row in rows
        ],
    }


@router.get("/subjects/{subject_id}/chapters")
def get_subject_chapters(
        subject_id: str,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    learner = require_learning_user(user, db)

    subject = db.execute(
        text("""
            SELECT subject_id, subject_name
            FROM subjects
            WHERE subject_id = :subject_id
        """),
        {"subject_id": subject_id},
    ).mappings().first()

    if subject is None:
        raise HTTPException(
            status_code=404,
            detail="Subject not found.",
        )

    require_subject_access(
        db,
        learner.user_id,
        subject_id,
    )

    chapters = db.execute(
        text("""
            SELECT
                ch.id AS chapter_id,
                ch.title AS chapter_title,
                t.id AS topic_id,
                t.title AS topic_title,
                c.id AS course_id,
                c.title AS course_title,
                COUNT(l.id) AS lesson_count
            FROM courses c
            JOIN topics t ON t.course_id = c.id
            JOIN chapters ch ON ch.topic_id = t.id
            LEFT JOIN lessons l ON l.chapter_id = ch.id
            WHERE c.subject_id = :subject_id
              AND c.grade = :grade
            GROUP BY
                ch.id, ch.title, ch.sort_order,
                t.id, t.title,
                c.id, c.title
            ORDER BY
                c.title,
                t.title,
                ch.sort_order,
                ch.title,
                ch.id
        """),
        {"subject_id": subject_id, "grade": learner.grade or ""},
    ).mappings().all()

    return {
        "subject_id": subject_id,
        "subject_name": subject["subject_name"],
        "total_chapters": len(chapters),
        "chapters": [
            {
                "chapter_id": str(row["chapter_id"]),
                "chapter_title": row["chapter_title"],
                "topic_id": str(row["topic_id"]),
                "topic_title": row["topic_title"],
                "course_id": str(row["course_id"]),
                "course_title": row["course_title"],
                "lesson_count": row["lesson_count"],
            }
            for row in chapters
        ],
    }


@router.get("/chapters/{chapter_id}/lessons")
def get_chapter_lessons(
        chapter_id: UUID,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    learner = require_learning_user(user, db)

    chapter = require_chapter_access(
        db,
        learner.user_id,
        chapter_id,
    )

    lessons = db.execute(
        text("""
            SELECT
                l.id,
                l.title,
                (
                    l.canonical_content IS NOT NULL
                    AND TRIM(l.canonical_content) <> ''
                ) AS has_content
            FROM lessons l
            WHERE l.chapter_id = :chapter_id
            ORDER BY l.sort_order, l.title, l.id
        """),
        {"chapter_id": chapter_id},
    ).mappings().all()

    return {
        "chapter_id": str(chapter_id),
        "chapter_title": chapter["title"],
        "subject_id": chapter["subject_id"],
        "total_lessons": len(lessons),
        "lessons": [
            {
                "lesson_id": str(row["id"]),
                "lesson_title": row["title"],
                "has_content": row["has_content"],
            }
            for row in lessons
        ],
    }


@router.get("/lessons/{lesson_id}")
def get_lesson(
        lesson_id: UUID,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    learner = require_learning_user(user, db)

    lesson = require_lesson_access(
        db,
        learner.user_id,
        lesson_id,
    )

    question_count = db.execute(
        text("""
            SELECT COUNT(*)
            FROM questions
            WHERE lesson_id = :lesson_id
              AND subject_id = :subject_id
              AND grade = :grade
              AND is_active = TRUE
        """),
        {
            "lesson_id": lesson_id,
            "subject_id": lesson["subject_id"],
            "grade": learner.grade or "",
        },
    ).scalar()

    # Check the authenticated learner's completion status.
    is_completed = db.execute(
        text("""
            SELECT EXISTS (
                SELECT 1
                FROM progress
                WHERE learner_id = :learner_id
                  AND lesson_id = :lesson_id
                  AND status = 'completed'
            )
        """),
        {
            "learner_id": learner.user_id,
            "lesson_id": lesson_id,
        },
    ).scalar()

    content = lesson["canonical_content"] or ""

    return {
        "lesson_id": str(lesson["id"]),
        "lesson_title": lesson["title"],
        "chapter_id": str(lesson["chapter_id"]),
        "chapter_title": lesson["chapter_title"],
        "topic_title": lesson["topic_title"],
        "course_title": lesson["course_title"],
        "subject_id": lesson["subject_id"],
        "content": content,
        "ai_chat_available": bool(content.strip()),
        "quiz_available": question_count > 0,
        "quiz_question_count": question_count,
        "is_completed": bool(is_completed),
    }