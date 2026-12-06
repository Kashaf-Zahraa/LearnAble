"""Authenticated AI tutor and conversation history APIs."""

from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from database import get_db
from models import User, LearnerPreferences
from security import current_user

from learning_access import (
    require_learning_user,
    require_lesson_access,
)

from .pipeline import (
    prepare_context,
    generate_from_context,
    stream_from_context,
)

import json
from fastapi.responses import StreamingResponse
from database import SessionLocal


router = APIRouter(
    tags=["AI Tutor"]
)

MAX_HISTORY_MESSAGES = 6


class ChatRequest(BaseModel):
    lesson_id: UUID
    chat_id: UUID | None = None
    question: str = Field(
        min_length=1,
        max_length=1000,
    )


def require_chat_access(
        db: Session,
        chat_id: UUID,
        learner_id: UUID,
        lesson_id: UUID | None = None,
) -> dict:
    """Verify conversation ownership and lesson association."""

    chat = db.execute(
        text("""
            SELECT
                id,
                learner_id,
                lesson_id,
                created_at
            FROM ai_chats
            WHERE id = :chat_id
              AND learner_id = :learner_id
        """),
        {
            "chat_id": chat_id,
            "learner_id": learner_id,
        },
    ).mappings().first()

    if chat is None:
        raise HTTPException(
            status_code=404,
            detail="Conversation not found.",
        )

    if (
            lesson_id is not None
            and chat["lesson_id"] != lesson_id
    ):
        raise HTTPException(
            status_code=400,
            detail="Conversation belongs to another lesson.",
        )

    return dict(chat)


def load_recent_history(
        db: Session,
        chat_id: UUID,
) -> list[dict]:
    """Load recent messages in chronological order."""

    messages = db.execute(
        text("""
            SELECT role, content
            FROM ai_chat_messages
            WHERE chat_id = :chat_id
            ORDER BY created_at DESC, id DESC
            LIMIT :message_limit
        """),
        {
            "chat_id": chat_id,
            "message_limit": MAX_HISTORY_MESSAGES,
        },
    ).mappings().all()

    return [
        {
            "role": message["role"],
            "content": message["content"],
        }
        for message in reversed(messages)
    ]


@router.post("/ai/chat")
def send_chat_message(
        payload: ChatRequest,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Generate and save a lesson-grounded AI response."""

    question = payload.question.strip()

    if not question:
        raise HTTPException(
            status_code=422,
            detail="Question cannot be empty.",
        )

    try:
        learner = require_learning_user(
            user=user,
            db=db,
        )

        learner_id = learner.user_id

        lesson = require_lesson_access(
            db=db,
            learner_id=learner_id,
            lesson_id=payload.lesson_id,
        )

        if not (lesson["canonical_content"] or "").strip():
            raise HTTPException(
                status_code=400,
                detail="This lesson has no educational content.",
            )

        learner_age = learner.age
        learner_grade = learner.grade
        lesson_title = lesson["title"]

        preferences = db.get(
            LearnerPreferences,
            learner_id,
        )

        simplified = False

        if preferences is not None:
            simplified = (
                    str(preferences.simplified)
                    .strip()
                    .lower()
                    in {"on", "true", "yes", "enabled"}
            )

        history = []

        if payload.chat_id is not None:

            require_chat_access(
                db=db,
                chat_id=payload.chat_id,
                learner_id=learner_id,
                lesson_id=payload.lesson_id,
            )

            history = load_recent_history(
                db=db,
                chat_id=payload.chat_id,
            )

        # Automatically index new or updated lessons.
        prepared = prepare_context(
            db=db,
            lesson_id=str(payload.lesson_id),
            question=question,
            history=history,
        )

        # Release database locks before LLM generation.
        db.commit()

        result = generate_from_context(
            prepared=prepared,
            learner_age=learner_age,
            learner_grade=learner_grade,
            simplified=simplified,
            history=history,
        )

        # Revalidate lesson access before saving.
        require_lesson_access(
            db=db,
            learner_id=learner_id,
            lesson_id=payload.lesson_id,
        )

        chat_id = payload.chat_id

        if chat_id is None:

            chat_id = db.execute(
                text("""
                    INSERT INTO ai_chats (
                        learner_id,
                        lesson_id
                    )
                    VALUES (
                        :learner_id,
                        :lesson_id
                    )
                    RETURNING id
                """),
                {
                    "learner_id": learner_id,
                    "lesson_id": payload.lesson_id,
                },
            ).scalar_one()

        else:

            require_chat_access(
                db=db,
                chat_id=chat_id,
                learner_id=learner_id,
                lesson_id=payload.lesson_id,
            )

        # Save both messages in one transaction.
        db.execute(
            text("""
                INSERT INTO ai_chat_messages (
                    chat_id,
                    role,
                    content,
                    created_at
                )
                VALUES (
                    :chat_id,
                    'user',
                    :content,
                    clock_timestamp()
                )
            """),
            {
                "chat_id": chat_id,
                "content": question,
            },
        )

        db.execute(
            text("""
                INSERT INTO ai_chat_messages (
                    chat_id,
                    role,
                    content,
                    created_at
                )
                VALUES (
                    :chat_id,
                    'assistant',
                    :content,
                    clock_timestamp()
                )
            """),
            {
                "chat_id": chat_id,
                "content": result["answer"],
            },
        )

        db.commit()

        return {
            "chat_id": str(chat_id),
            "lesson_id": str(payload.lesson_id),
            "lesson_title": lesson_title,
            "question": question,
            "answer": result["answer"],
            "sources": result["sources"],
            "context_found": result["context_found"],
            "answered": result["answered"],
            "indexing_status": result["indexing_status"],
        }

    except HTTPException:
        db.rollback()
        raise

    except SQLAlchemyError as exc:
        db.rollback()

        raise HTTPException(
            status_code=503,
            detail="Database operation failed.",
        ) from exc

    except RuntimeError as exc:
        db.rollback()

        raise HTTPException(
            status_code=503,
            detail="AI Tutor is temporarily unavailable.",
        ) from exc

    except ValueError as exc:
        db.rollback()

        raise HTTPException(
            status_code=400,
            detail=str(exc),
        ) from exc


@router.get("/lessons/{lesson_id}/chats")
def get_lesson_chats(
        lesson_id: UUID,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Retrieve the learner's conversations for a lesson."""

    learner = require_learning_user(
        user=user,
        db=db,
    )

    require_lesson_access(
        db=db,
        learner_id=learner.user_id,
        lesson_id=lesson_id,
    )

    chats = db.execute(
        text("""
            SELECT
                c.id,
                c.created_at,

                COALESCE(
                    (
                        SELECT first_message.content
                        FROM ai_chat_messages first_message
                        WHERE first_message.chat_id = c.id
                          AND first_message.role = 'user'
                        ORDER BY
                            first_message.created_at ASC,
                            first_message.id ASC
                        LIMIT 1
                    ),
                    'New conversation'
                ) AS title,

                COUNT(m.id) AS message_count,

                COALESCE(
                    MAX(m.created_at),
                    c.created_at
                ) AS last_message_at

            FROM ai_chats c

            LEFT JOIN ai_chat_messages m
                ON m.chat_id = c.id

            WHERE c.learner_id = :learner_id
              AND c.lesson_id = :lesson_id

            GROUP BY c.id, c.created_at

            ORDER BY last_message_at DESC, c.id
        """),
        {
            "learner_id": learner.user_id,
            "lesson_id": lesson_id,
        },
    ).mappings().all()

    return {
        "lesson_id": str(lesson_id),
        "total_chats": len(chats),
        "chats": [
            {
                "chat_id": str(chat["id"]),
                "title": chat["title"],
                "created_at": chat["created_at"],
                "message_count": chat["message_count"],
                "last_message_at": chat["last_message_at"],
            }
            for chat in chats
        ],
    }


@router.get("/ai/chats/{chat_id}/messages")
def get_chat_messages(
        chat_id: UUID,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Retrieve messages from an owned conversation."""

    learner = require_learning_user(
        user=user,
        db=db,
    )

    chat = require_chat_access(
        db=db,
        chat_id=chat_id,
        learner_id=learner.user_id,
    )

    if chat["lesson_id"] is None:
        raise HTTPException(
            status_code=404,
            detail="The associated lesson is unavailable.",
        )

    require_lesson_access(
        db=db,
        learner_id=learner.user_id,
        lesson_id=chat["lesson_id"],
    )

    messages = db.execute(
        text("""
            SELECT
                id,
                role,
                content,
                created_at
            FROM ai_chat_messages
            WHERE chat_id = :chat_id
            ORDER BY created_at ASC, id ASC
        """),
        {"chat_id": chat_id},
    ).mappings().all()

    return {
        "chat_id": str(chat_id),
        "lesson_id": str(chat["lesson_id"]),
        "total_messages": len(messages),
        "messages": [
            {
                "message_id": str(message["id"]),
                "role": message["role"],
                "content": message["content"],
                "created_at": message["created_at"],
            }
            for message in messages
        ],
    }


@router.post("/ai/chat/stream")
def send_chat_message_stream(
        payload: ChatRequest,
        user: User = Depends(current_user),
        db: Session = Depends(get_db),
):
    """Stream and save a lesson-grounded AI response."""

    question = payload.question.strip()

    if not question:
        raise HTTPException(
            status_code=422,
            detail="Question cannot be empty.",
        )

    try:
        learner = require_learning_user(
            user=user,
            db=db,
        )

        learner_id = learner.user_id

        lesson = require_lesson_access(
            db=db,
            learner_id=learner_id,
            lesson_id=payload.lesson_id,
        )

        if not (lesson["canonical_content"] or "").strip():
            raise HTTPException(
                status_code=400,
                detail="This lesson has no educational content.",
            )

        learner_age = learner.age
        learner_grade = learner.grade
        lesson_title = lesson["title"]

        preferences = db.get(
            LearnerPreferences,
            learner_id,
        )

        simplified = False

        if preferences is not None:
            simplified = (
                    str(preferences.simplified)
                    .strip()
                    .lower()
                    in {"on", "true", "yes", "enabled"}
            )

        history = []

        if payload.chat_id is not None:

            require_chat_access(
                db=db,
                chat_id=payload.chat_id,
                learner_id=learner_id,
                lesson_id=payload.lesson_id,
            )

            history = load_recent_history(
                db=db,
                chat_id=payload.chat_id,
            )

        # Release the initial database transaction.
        db.commit()

    except HTTPException:
        db.rollback()
        raise

    except SQLAlchemyError as exc:
        db.rollback()

        raise HTTPException(
            status_code=503,
            detail="Database operation failed.",
        ) from exc

    def encode_event(event: dict) -> str:
        """Encode one newline-delimited JSON event."""

        return json.dumps(
            event,
            ensure_ascii=False,
        ) + "\n"

    def event_stream():

        stream = None

        try:
            yield encode_event({
                "type": "status",
                "message": "Preparing lesson context...",
            })

            # Prepare context using a separate database session.
            with SessionLocal() as stream_db:

                require_lesson_access(
                    db=stream_db,
                    learner_id=learner_id,
                    lesson_id=payload.lesson_id,
                )

                prepared = prepare_context(
                    db=stream_db,
                    lesson_id=str(payload.lesson_id),
                    question=question,
                    history=history,
                )

                stream_db.commit()

            yield encode_event({
                "type": "status",
                "message": "Lumi is thinking...",
            })

            stream = stream_from_context(
                prepared=prepared,
                learner_age=learner_age,
                learner_grade=learner_grade,
                simplified=simplified,
                history=history,
            )

            result = None

            for event in stream:

                if event["type"] == "token":

                    yield encode_event(event)

                elif event["type"] == "done":

                    result = event

            if result is None:
                raise RuntimeError(
                    "AI response was interrupted."
                )

            # Save only after generation completes.
            with SessionLocal() as save_db:

                require_lesson_access(
                    db=save_db,
                    learner_id=learner_id,
                    lesson_id=payload.lesson_id,
                )

                chat_id = payload.chat_id

                if chat_id is None:

                    chat_id = save_db.execute(
                        text("""
                            INSERT INTO ai_chats (
                                learner_id,
                                lesson_id
                            )
                            VALUES (
                                :learner_id,
                                :lesson_id
                            )
                            RETURNING id
                        """),
                        {
                            "learner_id": learner_id,
                            "lesson_id": payload.lesson_id,
                        },
                    ).scalar_one()

                else:

                    require_chat_access(
                        db=save_db,
                        chat_id=chat_id,
                        learner_id=learner_id,
                        lesson_id=payload.lesson_id,
                    )

                save_db.execute(
                    text("""
                        INSERT INTO ai_chat_messages (
                            chat_id,
                            role,
                            content,
                            created_at
                        )
                        VALUES (
                            :chat_id,
                            'user',
                            :content,
                            clock_timestamp()
                        )
                    """),
                    {
                        "chat_id": chat_id,
                        "content": question,
                    },
                )

                save_db.execute(
                    text("""
                        INSERT INTO ai_chat_messages (
                            chat_id,
                            role,
                            content,
                            created_at
                        )
                        VALUES (
                            :chat_id,
                            'assistant',
                            :content,
                            clock_timestamp()
                        )
                    """),
                    {
                        "chat_id": chat_id,
                        "content": result["answer"],
                    },
                )

                save_db.commit()

            # Confirm completion only after saving succeeds.
            yield encode_event({
                "type": "done",
                "chat_id": str(chat_id),
                "lesson_id": str(payload.lesson_id),
                "lesson_title": lesson_title,
                "question": question,
                "answer": result["answer"],
                "sources": result["sources"],
                "context_found": result["context_found"],
                "answered": result["answered"],
                "indexing_status": result["indexing_status"],
            })

        except HTTPException as exc:

            yield encode_event({
                "type": "error",
                "message": str(exc.detail),
            })

        except SQLAlchemyError:

            yield encode_event({
                "type": "error",
                "message": "Database operation failed.",
            })

        except (RuntimeError, ValueError):

            yield encode_event({
                "type": "error",
                "message": "AI Tutor is temporarily unavailable.",
            })

        finally:

            if stream is not None:
                stream.close()

    return StreamingResponse(
        event_stream(),
        media_type="application/x-ndjson",
        headers={
            "Cache-Control": "no-cache",
            "X-Accel-Buffering": "no",
        },
    )
