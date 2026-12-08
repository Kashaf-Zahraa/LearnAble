-- LearnAble: secure parent/teacher-to-learner linking.
-- Run once against the same PostgreSQL database used by backend/database.py.

CREATE TABLE IF NOT EXISTS learner_adult_links (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    learner_id UUID NOT NULL REFERENCES learners(user_id) ON DELETE CASCADE,
    adult_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    adult_role VARCHAR(10) NOT NULL CHECK (adult_role IN ('parent', 'teacher')),
    status VARCHAR(12) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (learner_id, adult_user_id, adult_role)
);

CREATE INDEX IF NOT EXISTS ix_learner_adult_links_adult
    ON learner_adult_links(adult_user_id, adult_role, status);
CREATE INDEX IF NOT EXISTS ix_learner_adult_links_learner
    ON learner_adult_links(learner_id, status);

-- One-time invite codes are stored as SHA-256 hashes, never as plaintext.
CREATE TABLE IF NOT EXISTS learner_link_invites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code_hash CHAR(64) NOT NULL UNIQUE,
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_for_role VARCHAR(10) NOT NULL CHECK (created_for_role IN ('parent', 'teacher')),
    expires_at TIMESTAMPTZ NOT NULL,
    redeemed_at TIMESTAMPTZ,
    redeemed_by UUID REFERENCES learners(user_id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_learner_link_invites_creator
    ON learner_link_invites(created_by, expires_at);
