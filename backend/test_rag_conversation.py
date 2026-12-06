"""Test conversational RAG functionality."""

import time

from sqlalchemy import text

from database import SessionLocal

from rag.pipeline import (
    prepare_context,
    generate_from_context,
)


def main():
    db = SessionLocal()

    try:
        lessons = db.execute(
            text("""
                SELECT id, title
                FROM lessons
                WHERE canonical_content IS NOT NULL
                  AND TRIM(canonical_content) <> ''
                ORDER BY title
            """)
        ).mappings().all()

        if not lessons:
            print("No lessons available.")
            return

        print("\n--- LearnAble Conversational AI Tutor ---\n")

        for index, lesson in enumerate(
                lessons,
                start=1,
        ):
            print(f"{index}. {lesson['title']}")

        choice = int(
            input("\nSelect lesson number: ")
        )

        if choice < 1 or choice > len(lessons):
            print("Invalid lesson selection.")
            return

        lesson = lessons[choice - 1]

        lesson_id = str(lesson["id"])

        db.rollback()

        history = []

        print("\nSelected lesson:", lesson["title"])
        print("Learner age: 9")
        print("Learner grade: Grade 4")
        print("Simplified mode: Enabled")

        print("\nType 'clear' to reset conversation.")
        print("Type 'exit' to stop.")

        while True:

            question = input(
                "\nYou: "
            ).strip()

            if question.lower() == "exit":
                break

            if question.lower() == "clear":
                history.clear()
                print("Conversation cleared.")
                continue

            if not question:
                continue

            start_time = time.perf_counter()

            try:

                prepared = prepare_context(
                    db=db,
                    lesson_id=lesson_id,
                    question=question,
                    history=history,
                )

                db.commit()

                result = generate_from_context(
                    prepared=prepared,
                    learner_age=9,
                    learner_grade="Grade 4",
                    simplified=True,
                    history=history,
                )

            except Exception as exc:
                db.rollback()
                print("\nError:", exc)
                continue

            elapsed = (
                    time.perf_counter() - start_time
            )

            print("\nAI Tutor:")
            print(result["answer"])

            print(
                "\nContext found:",
                result["context_found"],
            )

            print(
                "Answered:",
                result["answered"],
            )

            print(
                "Indexing status:",
                result["indexing_status"],
            )

            print(
                "Response time:",
                round(elapsed, 2),
                "seconds",
            )

            if result["sources"]:
                print("\nRetrieved sources:")

                for source in result["sources"]:
                    print(
                        f"- {source['lesson_title']} | "
                        f"Chunk {source['chunk_index']} | "
                        f"Similarity: {source['similarity']}"
                    )

            history.append({
                "role": "user",
                "content": question,
            })

            history.append({
                "role": "assistant",
                "content": result["answer"],
            })

            history = history[-6:]

    except ValueError as exc:
        print("Invalid input:", exc)

    finally:
        db.close()


if __name__ == "__main__":
    main()