"""Generate embeddings for all lessons in LearnAble."""

from database import SessionLocal
from rag.indexer import index_all_lessons


def main():
    db = SessionLocal()

    try:
        results = index_all_lessons(db)

        db.commit()

        print("\n--- LearnAble Lesson Indexing ---\n")

        for result in results:
            print(
                f"Lesson: {result['title']} | "
                f"Status: {result['status']} | "
                f"Chunks: {result['chunks']}"
            )

        print(f"\nTotal lessons processed: {len(results)}")
        print(
            "Total chunks:",
            sum(result["chunks"] for result in results)
        )

        print("\nIndexing completed successfully.")

    except Exception:
        db.rollback()
        raise

    finally:
        db.close()


if __name__ == "__main__":
    main()