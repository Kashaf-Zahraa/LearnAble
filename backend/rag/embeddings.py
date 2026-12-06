"""Generate semantic embeddings using the local Ollama API."""

import math
import os

import requests


OLLAMA_BASE_URL = os.getenv(
    "OLLAMA_BASE_URL",
    "http://localhost:11434",
).rstrip("/")

EMBEDDING_MODEL = "nomic-embed-text"
EMBEDDING_DIMENSION = 768


def generate_embedding(
        text: str,
        is_query: bool = False,
) -> list[float]:

    if not text or not text.strip():
        raise ValueError("Cannot embed empty text.")

    prefix = (
        "search_query: "
        if is_query
        else "search_document: "
    )

    payload = {
        "model": EMBEDDING_MODEL,
        "input": prefix + text.strip(),
        "truncate": False,
    }

    try:
        response = requests.post(
            f"{OLLAMA_BASE_URL}/api/embed",
            json=payload,
            timeout=120,
        )

        response.raise_for_status()
        data = response.json()

    except requests.RequestException as exc:
        raise RuntimeError(
            "Unable to generate embedding using Ollama."
        ) from exc

    embeddings = data.get("embeddings", [])

    if not embeddings:
        raise RuntimeError(
            "Ollama returned no embeddings."
        )

    embedding = embeddings[0]

    if len(embedding) != EMBEDDING_DIMENSION:
        raise RuntimeError(
            f"Expected {EMBEDDING_DIMENSION} dimensions, "
            f"received {len(embedding)}."
        )

    if not all(
            isinstance(value, (int, float))
            and math.isfinite(value)
            for value in embedding
    ):
        raise RuntimeError(
            "Ollama returned an invalid embedding."
        )

    return embedding


def embed_document(text: str) -> list[float]:
    return generate_embedding(text, is_query=False)


def embed_query(question: str) -> list[float]:
    return generate_embedding(question, is_query=True)