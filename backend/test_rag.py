"""Interactive test of the complete LearnAble RAG pipeline."""

import time

from sqlalchemy import text

from database import SessionLocal
from rag.pipeline import answer_question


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

        print("\n--- LearnAble AI Tutor ---\n")

        for index, lesson in enumerate(
                lessons, start=1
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

        print("\nSelected lesson:", lesson["title"])

        print("Test learner age: 9")
        print("Test learner grade: Grade 4")
        print("Simplified mode: Enabled")

        while True:

            question = input(
                "\nAsk AI Tutor (or exit): "
            ).strip()

            if question.lower() == "exit":
                break

            if not question:
                continue

            start_time = time.perf_counter()

            try:
                result = answer_question(
                    db=db,
                    lesson_id=lesson_id,
                    question=question,
                    learner_age=9,
                    learner_grade="Grade 4",
                    simplified=True,
                )

                db.commit()

            except Exception as exc:
                db.rollback()
                print("\nError:", exc)
                continue

            elapsed = (
                    time.perf_counter() - start_time
            )

            print("\n--- AI Tutor Answer ---\n")
            print(result["answer"])

            print(
                "\nContext found:",
                result["context_found"],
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
                        f"Similarity: "
                        f"{source['similarity']}"
                    )

    except ValueError as exc:
        print("Invalid input:", exc)

    finally:
        db.close()


if __name__ == "__main__":
    main()