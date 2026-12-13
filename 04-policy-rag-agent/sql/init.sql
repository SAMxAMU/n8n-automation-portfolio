CREATE EXTENSION IF NOT EXISTS vector;

-- Audit trail: every question and answer is logged.
CREATE TABLE IF NOT EXISTS qa_log (
  id SERIAL PRIMARY KEY,
  asked_at TIMESTAMPTZ DEFAULT now(),
  session_id TEXT,
  question TEXT,
  answer TEXT
);
