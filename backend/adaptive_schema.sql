
-- 1. Question bank
CREATE TABLE IF NOT EXISTS questions (
    question_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    subject_id UUID NOT NULL REFERENCES subjects(subject_id),
    grade VARCHAR(30) NOT NULL,
    question_text TEXT NOT NULL,
    question_type VARCHAR(20) NOT NULL DEFAULT 'mcq',
    options JSONB NOT NULL DEFAULT '[]'::jsonb,
    correct_answer TEXT NOT NULL,
    explanation TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 2. Individual learner Elo ratings per subject
CREATE TABLE IF NOT EXISTS learner_elo (
    learner_id UUID REFERENCES learners(learner_id),
    subject_id UUID REFERENCES subjects(subject_id),
    rating NUMERIC(8,2) NOT NULL DEFAULT 1200,
    total_attempts INTEGER NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (learner_id, subject_id)
);

-- 3. Elo rating for each question
CREATE TABLE IF NOT EXISTS question_elo (
    question_id UUID PRIMARY KEY REFERENCES questions(question_id),
    rating NUMERIC(8,2) NOT NULL DEFAULT 1200,
    total_attempts INTEGER NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 4. Learner quiz attempt history
CREATE TABLE IF NOT EXISTS quiz_attempts (
    attempt_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    learner_id UUID NOT NULL REFERENCES learners(learner_id),
    question_id UUID NOT NULL REFERENCES questions(question_id),
    selected_answer TEXT,
    is_correct BOOLEAN NOT NULL,
    response_time_seconds INTEGER CHECK (response_time_seconds >= 0),
    predicted_probability NUMERIC(6,5),
    learner_elo_before NUMERIC(8,2),
    question_elo_before NUMERIC(8,2),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_attempts_learner
ON quiz_attempts(learner_id, created_at);

CREATE INDEX IF NOT EXISTS idx_attempts_question
ON quiz_attempts(question_id);
