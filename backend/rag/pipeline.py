"""Complete LearnAble RAG question-answering pipeline."""

from sqlalchemy.orm import Session

from .indexer import index_lesson
from .retriever import retrieve_chunks
from .generator import (
    generate_answer,
    stream_answer,
    resolve_follow_up,
    FALLBACK_ANSWER,
)
from collections.abc import Iterator


def is_follow_up(question: str) -> bool:
    """Detect common conversational follow-up questions."""

    words = question.lower().strip().split()

    references = {
        "it",
        "they",
        "them",
        "this",
        "that",
        "these",
        "those",
        "its",
        "their",
    }

    cleaned_words = {
        word.strip(".,?!:;")
        for word in words
    }

    follow_up_prefixes = (
        "why",
        "how",
        "explain more",
        "tell me more",
        "give an example",
        "what about",
        "can you explain",
    )

    return (
            bool(cleaned_words.intersection(references))
            or (
                    len(words) <= 6
                    and question.lower().strip().startswith(
                follow_up_prefixes
            )
            )
    )

def build_retrieval_query(
        question: str,
        history: list[dict] | None = None,
) -> str:
    """Add recent conversational context for retrieval."""

    if not history or not is_follow_up(question):
        return question

    previous_question = ""
    previous_answer = ""

    for message in reversed(history):
        if (
                message.get("role") == "user"
                and message.get("content")
        ):
            previous_question = message["content"][:500]
            break

    if history[-1].get("role") == "assistant":
        previous_answer = history[-1].get(
            "content", ""
        )[:500]

    if previous_answer.strip() == FALLBACK_ANSWER:
        previous_answer = ""

    if not previous_question:
        return question

    return (
        f"Previous question: {previous_question}\n"
        f"Previous answer: {previous_answer}\n"
        f"Follow-up question: {question}"
    )

def prepare_context(
        db: Session,
        lesson_id: str,
        question: str,
        history: list[dict] | None = None,
) -> dict:
    """Index the lesson and retrieve relevant context."""

    if not question or not question.strip():
        raise ValueError("Question cannot be empty.")

    resolved_question = question.strip()

    # Resolve conversational references.
    if history and is_follow_up(question):
        resolved_question = resolve_follow_up(
            question=question,
            history=history,
        )

    # Automatically index new or updated lessons.
    indexing_result = index_lesson(
        db=db,
        lesson_id=lesson_id,
    )

    # Retrieve using the resolved question.
    chunks = retrieve_chunks(
        db=db,
        lesson_id=lesson_id,
        question=resolved_question,
    )

    # Use existing contextual retrieval if rewriting
    # did not resolve the follow-up question.
    if resolved_question == question.strip():

        retrieval_query = build_retrieval_query(
            question=question,
            history=history,
        )

        if retrieval_query != question:
            contextual_chunks = retrieve_chunks(
                db=db,
                lesson_id=lesson_id,
                question=retrieval_query,
            )

            combined = {}

            for chunk in chunks + contextual_chunks:
                key = chunk["chunk_index"]

                if (
                        key not in combined
                        or chunk["similarity"]
                        > combined[key]["similarity"]
                ):
                    combined[key] = chunk

            chunks = sorted(
                combined.values(),
                key=lambda item: (
                    -item["similarity"],
                    item["chunk_index"],
                ),
            )[:3]

    return {
        "lesson_id": lesson_id,
        "question": question,
        "resolved_question": resolved_question,
        "chunks": chunks,
        "indexing_status": indexing_result["status"],
    }

def generate_from_context(
        prepared: dict,
        learner_age: int | None = None,
        learner_grade: str | None = None,
        simplified: bool = False,
        history: list[dict] | None = None,
) -> dict:
    """Generate an answer without requiring a database session."""

    chunks = prepared["chunks"]

    if not chunks:
        return {
            "lesson_id": prepared["lesson_id"],
            "question": prepared["question"],
            "answer": FALLBACK_ANSWER,
            "sources": [],
            "context_found": False,
            "answered": False,
            "indexing_status": prepared["indexing_status"],
        }

    answer = generate_answer(
        question=prepared.get(
            "resolved_question",
            prepared["question"],
        ),
        chunks=chunks,
        learner_age=learner_age,
        learner_grade=learner_grade,
        simplified=simplified,
        history=history,
    )

    answered = (
            answer.strip().casefold()
            != FALLBACK_ANSWER.strip().casefold()
    )

    sources = []

    if answered:
        sources = [
            {
                "lesson_id": chunk["lesson_id"],
                "lesson_title": chunk["lesson_title"],
                "chunk_index": chunk["chunk_index"],
                "similarity": round(
                    chunk["similarity"], 4
                ),
            }
            for chunk in chunks
        ]

    return {
        "lesson_id": prepared["lesson_id"],
        "question": prepared["question"],
        "answer": answer,
        "sources": sources,
        "context_found": True,
        "answered": answered,
        "indexing_status": prepared["indexing_status"],
    }


def answer_question(
        db: Session,
        lesson_id: str,
        question: str,
        learner_age: int | None = None,
        learner_grade: str | None = None,
        simplified: bool = False,
        history: list[dict] | None = None,
) -> dict:
    """Run the complete RAG pipeline."""

    prepared = prepare_context(
        db=db,
        lesson_id=lesson_id,
        question=question,
        history=history,
    )

    return generate_from_context(
        prepared=prepared,
        learner_age=learner_age,
        learner_grade=learner_grade,
        simplified=simplified,
        history=history,
    )

def stream_from_context(
        prepared: dict,
        learner_age: int | None = None,
        learner_grade: str | None = None,
        simplified: bool = False,
        history: list[dict] | None = None,
) -> Iterator[dict]:
    """Stream a grounded answer and return final response metadata."""

    chunks = prepared["chunks"]

    answer_parts = []

    tokens = stream_answer(
        question=prepared.get(
            "resolved_question",
            prepared["question"],
        ),
        chunks=chunks,
        learner_age=learner_age,
        learner_grade=learner_grade,
        simplified=simplified,
        history=history,
    )

    try:
        for token in tokens:

            answer_parts.append(token)

            yield {
                "type": "token",
                "token": token,
            }

    finally:
        tokens.close()

    answer = "".join(answer_parts).strip()

    if not answer:
        raise RuntimeError(
            "AI Tutor returned an empty answer."
        )

    answered = (
            bool(chunks)
            and answer.casefold()
            != FALLBACK_ANSWER.strip().casefold()
    )

    sources = []

    if answered:
        sources = [
            {
                "lesson_id": chunk["lesson_id"],
                "lesson_title": chunk["lesson_title"],
                "chunk_index": chunk["chunk_index"],
                "similarity": round(
                    chunk["similarity"], 4
                ),
            }
            for chunk in chunks
        ]

    yield {
        "type": "done",
        "lesson_id": prepared["lesson_id"],
        "question": prepared["question"],
        "answer": answer,
        "sources": sources,
        "context_found": bool(chunks),
        "answered": answered,
        "indexing_status": prepared["indexing_status"],
    }