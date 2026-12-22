-- Sign in with GitHub: the account's stable numeric GitHub identifier (the login name can change)
ALTER TABLE users ADD COLUMN IF NOT EXISTS github_id VARCHAR(255) UNIQUE;
