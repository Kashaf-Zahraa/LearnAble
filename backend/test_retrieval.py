"""Interactive test for LearnAble semantic retrieval."""

from sqlalchemy import text

from database import SessionLocal
from rag.indexer import index_lesson
from rag.retriever import retrieve_chunks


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
            print("No educational lessons found.")
            return

        print("\n--- Available Lessons ---\n")

        for index, lesson in enumerate(lessons, start=1):
            print(f"{index}. {lesson['title']}")

        choice = int(input("\nSelect lesson number: "))

        if choice < 1 or choice > len(lessons):
            print("Invalid lesson selection.")
            return

        lesson = lessons[choice - 1]
        lesson_id = str(lesson["id"])

        # Ensure new or updated content is indexed.
        indexing_result = index_lesson(db, lesson_id)

        db.commit()

        print("\nIndexing status:", indexing_result["status"])
        print("Selected lesson:", lesson["title"])

        while True:

            question = input(
                "\nEnter question (or exit): "
            ).strip()

            if question.lower() == "exit":
                break

            if not question:
                continue

            results = retrieve_chunks(
                db=db,
                lesson_id=lesson_id,
                question=question,
                top_k=3,
            )

            db.rollback()

            if not results:
                print("\nNo relevant chunks found.")
                continue

            print("\n--- Retrieved Chunks ---")

            for index, result in enumerate(
                    results,
                    start=1,
            ):

                print(f"\nResult {index}")
                print("Lesson:", result["lesson_title"])
                print("Chunk:", result["chunk_index"])

                print(
                    "Similarity:",
                    round(result["similarity"], 4),
                )

                print("Content:")
                print(result["chunk_text"])

    except ValueError as exc:
        print("Invalid input:", exc)

    except Exception:
        db.rollback()
        raise

    finally:
        db.close()


if __name__ == "__main__":
    main()