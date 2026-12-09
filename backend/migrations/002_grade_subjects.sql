-- LearnAble: grade-wise subjects, chapters and lessons.
-- Safe to run more than once. Only ADDS things; nothing is dropped or deleted.
-- Run AFTER 001_adult_learner_links.sql, rag_schema.sql and rag_seed.sql.

BEGIN;

-- One course = one (grade, subject), e.g. 'Grade 1' + 'english'.
-- The text must match learners.grade and questions.grade exactly
-- ('Kindergarten', 'Grade 1', ... 'Grade 5').
ALTER TABLE courses  ADD COLUMN IF NOT EXISTS grade VARCHAR(30);

-- Order chapters and lessons by number instead of alphabetically.
ALTER TABLE chapters ADD COLUMN IF NOT EXISTS sort_order INTEGER NOT NULL DEFAULT 0;
ALTER TABLE lessons  ADD COLUMN IF NOT EXISTS sort_order INTEGER NOT NULL DEFAULT 0;

-- Wasara's existing course: Grade 4 Science (Plants).
UPDATE courses SET grade = 'Grade 4'
WHERE id = '10000000-0000-4000-8000-000000000001' AND grade IS NULL;

UPDATE chapters SET sort_order = 1
WHERE id = '30000000-0000-4000-8000-000000000001' AND sort_order = 0;

UPDATE lessons SET sort_order = 1
WHERE id = '40000000-0000-4000-8000-000000000001' AND sort_order = 0;
UPDATE lessons SET sort_order = 2
WHERE id = '40000000-0000-4000-8000-000000000002' AND sort_order = 0;
UPDATE lessons SET sort_order = 3
WHERE id = '40000000-0000-4000-8000-000000000003' AND sort_order = 0;

-- At most one course per (grade, subject).
CREATE UNIQUE INDEX IF NOT EXISTS uq_courses_grade_subject
    ON courses (grade, subject_id)
    WHERE grade IS NOT NULL AND subject_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_courses_grade ON courses (grade);

COMMIT;
