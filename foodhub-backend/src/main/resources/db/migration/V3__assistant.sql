CREATE TABLE assistant_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    sender VARCHAR(20) NOT NULL CHECK (sender IN ('USER', 'ASSISTANT')),
    content TEXT NOT NULL,
    -- Product and voucher cards shown under an answer, as they were at that time
    cards JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_assistant_messages_user_created ON assistant_messages (user_id, created_at DESC);

-- Separate from the messages so clearing the chat does not reset the daily limit
CREATE TABLE assistant_usage (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    usage_date DATE NOT NULL,
    used INT NOT NULL DEFAULT 0 CHECK (used >= 0),
    PRIMARY KEY (user_id, usage_date)
);
