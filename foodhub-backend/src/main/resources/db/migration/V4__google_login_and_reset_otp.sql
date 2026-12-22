-- V4 (not V3): some dev databases already applied V3__assistant.sql from the AI assistant branch
-- Sign in with Google: the account's stable Google identifier ("sub" claim)
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_id VARCHAR(255) UNIQUE;

-- Password reset by 6-digit code: the code is checked first, then exchanged for the reset token
ALTER TABLE password_reset_tokens ADD COLUMN IF NOT EXISTS otp_hash VARCHAR(64);
ALTER TABLE password_reset_tokens ADD COLUMN IF NOT EXISTS attempts INT NOT NULL DEFAULT 0;
