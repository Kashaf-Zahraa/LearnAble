BEGIN;

-- 1. Connect existing courses with subjects
ALTER TABLE courses
ADD COLUMN IF NOT EXISTS subject_id VARCHAR(30)
REFERENCES subjects(subject_id) ON DELETE RESTRICT;


-- 2. Connect quiz questions with lessons
ALTER TABLE questions
ADD COLUMN IF NOT EXISTS lesson_id UUID
REFERENCES lessons(id) ON DELETE SET NULL;


-- 3. Connect AI chat sessions with lessons
ALTER TABLE ai_chats
ADD COLUMN IF NOT EXISTS lesson_id UUID
REFERENCES lessons(id) ON DELETE SET NULL;


-- 4. Store lesson chunks and their embeddings
CREATE TABLE IF NOT EXISTS lesson_embeddings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    lesson_id UUID NOT NULL
        REFERENCES lessons(id) ON DELETE CASCADE,

    chunk_index INTEGER NOT NULL
        CHECK (chunk_index >= 0),

    chunk_text TEXT NOT NULL,

    embedding REAL[] NOT NULL,

    embedding_model VARCHAR(100) NOT NULL
        DEFAULT 'nomic-embed-text',

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        array_ndims(embedding) = 1
        AND cardinality(embedding) = 768
        AND array_position(embedding, NULL) IS NULL
    ),

    UNIQUE (lesson_id, chunk_index)
);


-- 5. Store AI chat messages
CREATE TABLE IF NOT EXISTS ai_chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    chat_id UUID NOT NULL
        REFERENCES ai_chats(id) ON DELETE CASCADE,

    role VARCHAR(20) NOT NULL
        CHECK (role IN ('user', 'assistant')),

    content TEXT NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 6. Create indexes for efficient retrieval
CREATE INDEX IF NOT EXISTS idx_courses_subject
ON courses(subject_id);

CREATE INDEX IF NOT EXISTS idx_questions_lesson
ON questions(lesson_id);

CREATE INDEX IF NOT EXISTS idx_ai_chats_lesson
ON ai_chats(lesson_id);

CREATE INDEX IF NOT EXISTS idx_ai_chat_messages_chat
ON ai_chat_messages(chat_id, created_at);

COMMIT;