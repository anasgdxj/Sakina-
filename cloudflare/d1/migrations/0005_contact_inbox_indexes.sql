-- Performance indexes for the existing Sakina contact inbox.
CREATE INDEX IF NOT EXISTS idx_contact_messages_status_created
  ON contact_messages(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_contact_messages_ip_created
  ON contact_messages(ip_digest, created_at DESC);
