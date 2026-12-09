BEGIN;

ALTER TABLE progress
ADD COLUMN IF NOT EXISTS completed_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_progress_learner_completed
ON progress (learner_id, completed_at)
WHERE status = 'completed';

COMMIT;