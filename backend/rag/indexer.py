"""Index educational lessons from PostgreSQL."""

from sqlalchemy import text
from sqlalchemy.orm import Session

from .chunking import chunk_text
from .embeddings import embed_document, EMBEDDING_MODEL


def index_lesson(
        db: Session,
        lesson_id: str,
) -> dict:
    """
    Index a lesson dynamically.

    Reuse existing embeddings if content is unchanged.
    Regenerate embeddings if content has changed.
    """

    lesson = db.execute(
        text("""
            SELECT id, title, canonical_content
            FROM lessons
            WHERE id = :lesson_id
            FOR UPDATE
        """),
        {"lesson_id": lesson_id},
    ).mappings().first()

    if lesson is None:
        raise ValueError("Lesson not found.")

    content = lesson["canonical_content"] or ""

    chunks = chunk_text(content)

    existing = db.execute(
        text("""
            SELECT chunk_index, chunk_text, embedding_model
            FROM lesson_embeddings
            WHERE lesson_id = :lesson_id
            ORDER BY chunk_index
        """),
        {"lesson_id": lesson_id},
    ).mappings().all()

    unchanged = (
            len(existing) == len(chunks)
            and all(
        row["chunk_index"] == index
        and row["chunk_text"] == chunks[index]
        and row["embedding_model"] == EMBEDDING_MODEL
        for index, row in enumerate(existing)
    )
    )

    if unchanged:
        return {
            "lesson_id": str(lesson["id"]),
            "title": lesson["title"],
            "status": "unchanged" if chunks else "empty",
            "chunks": len(chunks),
        }

    # Generate all embeddings before replacing old ones.
    embeddings = [
        embed_document(chunk)
        for chunk in chunks
    ]

    db.execute(
        text("""
            DELETE FROM lesson_embeddings
            WHERE lesson_id = :lesson_id
        """),
        {"lesson_id": lesson_id},
    )

    for index, (chunk, embedding) in enumerate(
            zip(chunks, embeddings)
    ):
        db.execute(
            text("""
                INSERT INTO lesson_embeddings (
                    lesson_id,
                    chunk_index,
                    chunk_text,
                    embedding,
                    embedding_model
                )
                VALUES (
                    :lesson_id,
                    :chunk_index,
                    :chunk_text,
                    CAST(:embedding AS REAL[]),
                    :embedding_model
                )
            """),
            {
                "lesson_id": lesson_id,
                "chunk_index": index,
                "chunk_text": chunk,
                "embedding": embedding,
                "embedding_model": EMBEDDING_MODEL,
            },
        )

    return {
        "lesson_id": str(lesson["id"]),
        "title": lesson["title"],
        "status": "indexed" if chunks else "empty",
        "chunks": len(chunks),
    }


def index_all_lessons(db: Session) -> list[dict]:
    """Index every lesson currently stored in PostgreSQL."""

    lesson_ids = db.execute(
        text("""
            SELECT id
            FROM lessons
            ORDER BY id
        """)
    ).scalars().all()

    results = []

    for lesson_id in lesson_ids:
        result = index_lesson(db, str(lesson_id))
        results.append(result)

    return results