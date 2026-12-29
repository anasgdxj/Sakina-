CREATE TABLE IF NOT EXISTS sakina_rate_limits (
  scope TEXT NOT NULL,
  key_hash TEXT NOT NULL,
  window_start TEXT NOT NULL,
  request_count INTEGER NOT NULL DEFAULT 0 CHECK (request_count >= 0),
  expires_at TEXT NOT NULL,
  PRIMARY KEY (scope, key_hash, window_start)
);

CREATE INDEX IF NOT EXISTS idx_sakina_rate_limits_expiry
  ON sakina_rate_limits(expires_at);

DELETE FROM sakina_rate_limits
WHERE expires_at < CURRENT_TIMESTAMP;
