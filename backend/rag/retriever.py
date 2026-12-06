"""Retrieve relevant educational content using cosine similarity."""

import numpy as np

from sqlalchemy import text
from sqlalchemy.orm import Session

from .embeddings import (
    embed_query,
    EMBEDDING_MODEL,
    EMBEDDING_DIMENSION,
)


def cosine_similarity(
        vector_a: list[float],
        vector_b: list[float],
) -> float:
    """Calculate cosine similarity between two embeddings."""

    a = np.asarray(vector_a, dtype=np.float64)
    b = np.asarray(vector_b, dtype=np.float64)

    if (
            a.shape != (EMBEDDING_DIMENSION,)
            or b.shape != (EMBEDDING_DIMENSION,)
    ):
        raise ValueError("Invalid embedding dimensions.")

    if not np.isfinite(a).all() or not np.isfinite(b).all():
        raise ValueError("Invalid embedding values.")

    norm_a = np.linalg.norm(a)
    norm_b = np.linalg.norm(b)

    if norm_a == 0 or norm_b == 0:
        return 0.0

    score = np.dot(a, b) / (norm_a * norm_b)

    return float(np.clip(score, -1.0, 1.0))


def retrieve_chunks(
        db: Session,
        lesson_id: str,
        question: str,
        top_k: int = 3,
        min_similarity: float = 0.60,
) -> list[dict]:
    """
    Retrieve the most relevant chunks for a selected lesson.

    Results are sorted from highest to lowest similarity.
    """

    if not question or not question.strip():
        raise ValueError("Question cannot be empty.")

    if top_k <= 0:
        raise ValueError("top_k must be positive.")

    if not -1.0 <= min_similarity <= 1.0:
        raise ValueError("Invalid similarity threshold.")

    rows = db.execute(
        text("""
            SELECT
                e.lesson_id,
                e.chunk_index,
                e.chunk_text,
                e.embedding,
                l.title AS lesson_title
            FROM lesson_embeddings e
            JOIN lessons l
                ON l.id = e.lesson_id
            WHERE e.lesson_id = :lesson_id
              AND e.embedding_model = :embedding_model
        """),
        {
            "lesson_id": lesson_id,
            "embedding_model": EMBEDDING_MODEL,
        },
    ).mappings().all()

    if not rows:
        return []

    question_embedding = embed_query(question)

    results = []

    for row in rows:

        score = cosine_similarity(
            question_embedding,
            row["embedding"],
        )

        if score >= min_similarity:
            results.append({
                "lesson_id": str(row["lesson_id"]),
                "lesson_title": row["lesson_title"],
                "chunk_index": row["chunk_index"],
                "chunk_text": row["chunk_text"],
                "similarity": score,
            })

    results.sort(
        key=lambda item: (
            -item["similarity"],
            item["chunk_index"],
        )
    )

    return results[:top_k]