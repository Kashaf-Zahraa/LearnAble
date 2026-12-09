BEGIN;

CREATE TABLE IF NOT EXISTS learner_achievements (
    learner_id UUID NOT NULL,
    achievement_key VARCHAR(50) NOT NULL,
    unlocked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    PRIMARY KEY (learner_id, achievement_key),

    CONSTRAINT learner_achievements_learner_fkey
        FOREIGN KEY (learner_id)
        REFERENCES learners(user_id)
        ON DELETE CASCADE
);

COMMIT;