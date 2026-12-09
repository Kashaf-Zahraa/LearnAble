"""Permanent learner achievements and milestone calculations."""

from sqlalchemy import text
from sqlalchemy.orm import Session


ACHIEVEMENTS = [
    {
        "key": "first_voyage",
        "title": "First Voyage",
        "description": "Complete your first lesson.",
        "icon": "sailboat",
        "metric": "completed_lessons",
        "target": 1,
    },
    {
        "key": "rising_star",
        "title": "Rising Star",
        "description": "Earn 10 stars.",
        "icon": "star",
        "metric": "total_stars",
        "target": 10,
    },
    {
        "key": "quiz_explorer",
        "title": "Quiz Explorer",
        "description": "Correctly answer 10 different questions.",
        "icon": "brain",
        "metric": "correct_questions",
        "target": 10,
    },
    {
        "key": "island_explorer",
        "title": "Island Explorer",
        "description": "Complete 5 lessons.",
        "icon": "compass",
        "metric": "completed_lessons",
        "target": 5,
    },
    {
        "key": "star_collector",
        "title": "Star Collector",
        "description": "Earn 50 stars.",
        "icon": "sparkles",
        "metric": "total_stars",
        "target": 50,
    },
    {
        "key": "streak_master",
        "title": "Streak Master",
        "description": "Learn for 7 consecutive days.",
        "icon": "flame",
        "metric": "longest_streak",
        "target": 7,
    },
    {
        "key": "knowledge_champion",
        "title": "Knowledge Champion",
        "description": "Complete 20 lessons.",
        "icon": "book",
        "metric": "completed_lessons",
        "target": 20,
    },
    {
        "key": "super_learner",
        "title": "Super Learner",
        "description": "Earn 100 stars.",
        "icon": "trophy",
        "metric": "total_stars",
        "target": 100,
    },
]


def calculate_longest_streak(activity_days):
    """Calculate the longest streak from recorded activity dates."""

    dates = sorted({
        day for day in activity_days if day is not None
    })

    longest = 0
    current = 0
    previous = None

    for day in dates:
        if previous is not None and (day - previous).days == 1:
            current += 1
        else:
            current = 1

        longest = max(longest, current)
        previous = day

    return longest


def sync_achievements(
        db: Session,
        learner_id,
        stats: dict,
):
    """Unlock eligible achievements and return their current status."""

    # Store newly earned achievements permanently.
    for achievement in ACHIEVEMENTS:
        current = int(stats[achievement["metric"]])
        target = achievement["target"]

        if current >= target:
            db.execute(
                text("""
                    INSERT INTO learner_achievements (
                        learner_id,
                        achievement_key
                    )
                    VALUES (
                        :learner_id,
                        :achievement_key
                    )
                    ON CONFLICT (
                        learner_id,
                        achievement_key
                    )
                    DO NOTHING
                """),
                {
                    "learner_id": learner_id,
                    "achievement_key": achievement["key"],
                },
            )

    # Retrieve permanently unlocked achievements.
    rows = db.execute(
        text("""
            SELECT achievement_key, unlocked_at
            FROM learner_achievements
            WHERE learner_id = :learner_id
        """),
        {"learner_id": learner_id},
    ).mappings().all()

    unlocked = {
        row["achievement_key"]: row["unlocked_at"]
        for row in rows
    }

    achievements = []

    for achievement in ACHIEVEMENTS:
        key = achievement["key"]
        target = achievement["target"]

        current = int(stats[achievement["metric"]])

        is_unlocked = key in unlocked

        progress = (
            target if is_unlocked
            else min(current, target)
        )

        achievements.append({
            **achievement,
            "current": current,
            "progress": progress,
            "unlocked": is_unlocked,
            "unlocked_at": (
                unlocked[key].isoformat()
                if is_unlocked
                else None
            ),
            "progress_percentage": round(
                progress / target * 100, 1
            ),
        })

    db.commit()

    # Select the closest locked achievement.
    locked = [
        achievement
        for achievement in achievements
        if not achievement["unlocked"]
    ]

    next_milestone = max(
        locked,
        key=lambda achievement:
        achievement["progress_percentage"],
        default=None,
    )

    return {
        "achievements": achievements,
        "unlocked_count": sum(
            1 for achievement in achievements
            if achievement["unlocked"]
        ),
        "total_achievements": len(ACHIEVEMENTS),
        "next_milestone": next_milestone,
    }