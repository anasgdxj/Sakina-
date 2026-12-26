PRAGMA foreign_keys = ON;

-- Sakina's central Cloudflare D1 schema.
-- Legacy Noor records live only in legacy_noor_* tables and never grant Plus access.

CREATE TABLE IF NOT EXISTS contact_messages (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  subject TEXT NOT NULL,
  message TEXT NOT NULL,
  created_at TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'NEW',
  ip_digest TEXT
);

CREATE TABLE IF NOT EXISTS sakina_site_metrics (
  metric TEXT PRIMARY KEY NOT NULL,
  value INTEGER NOT NULL DEFAULT 0 CHECK (value >= 0),
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sakina_site_reviews (
  id TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT NOT NULL CHECK (length(comment) BETWEEN 12 AND 400),
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at TEXT NOT NULL,
  moderated_at TEXT,
  moderated_by TEXT
);

CREATE INDEX IF NOT EXISTS idx_sakina_reviews_status_created
  ON sakina_site_reviews(status, created_at DESC);

CREATE TABLE IF NOT EXISTS sakina_admin_roles (
  uid TEXT PRIMARY KEY NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'support', 'viewer')),
  created_at TEXT NOT NULL,
  created_by TEXT
);

CREATE TABLE IF NOT EXISTS sakina_admin_audit_log (
  id TEXT PRIMARY KEY NOT NULL,
  actor_uid TEXT NOT NULL,
  action TEXT NOT NULL,
  target_type TEXT,
  target_id TEXT,
  reason TEXT,
  metadata_json TEXT,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_sakina_admin_audit_created
  ON sakina_admin_audit_log(created_at DESC);

CREATE TABLE IF NOT EXISTS publisher_content_library (
  id TEXT PRIMARY KEY NOT NULL,
  slot TEXT NOT NULL CHECK (slot IN ('morning', 'midday', 'evening')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  source_label TEXT NOT NULL,
  source_url TEXT,
  enabled INTEGER NOT NULL DEFAULT 0 CHECK (enabled IN (0, 1)),
  times_used INTEGER NOT NULL DEFAULT 0,
  last_used TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  source_system TEXT NOT NULL DEFAULT 'sakina',
  legacy_enabled INTEGER NOT NULL DEFAULT 0 CHECK (legacy_enabled IN (0, 1))
);

CREATE TABLE IF NOT EXISTS publisher_queue (
  id TEXT PRIMARY KEY NOT NULL,
  local_date TEXT NOT NULL,
  slot TEXT NOT NULL CHECK (slot IN ('morning', 'midday', 'evening')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  source_label TEXT NOT NULL,
  source_url TEXT,
  status TEXT NOT NULL DEFAULT 'paused_draft'
    CHECK (status IN ('paused_draft', 'scheduled', 'published', 'skipped')),
  legacy_status TEXT,
  telegram_status TEXT NOT NULL DEFAULT 'not_configured'
    CHECK (telegram_status IN ('sent', 'failed', 'not_configured')),
  telegram_message_id TEXT,
  created_at TEXT NOT NULL,
  published_at TEXT,
  source_system TEXT NOT NULL DEFAULT 'sakina',
  UNIQUE(local_date, slot, source_system)
);

CREATE INDEX IF NOT EXISTS idx_publisher_queue_status_date
  ON publisher_queue(status, local_date DESC);

CREATE TABLE IF NOT EXISTS publisher_manual_posts (
  id TEXT PRIMARY KEY NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  publish_at TEXT NOT NULL,
  repeat_rule TEXT NOT NULL DEFAULT 'none'
    CHECK (repeat_rule IN ('none', 'daily', 'weekly')),
  status TEXT NOT NULL DEFAULT 'paused_draft'
    CHECK (status IN ('paused_draft', 'scheduled', 'sending', 'sent', 'failed', 'cancelled')),
  buttons_json TEXT NOT NULL DEFAULT '[]',
  media_url TEXT,
  created_at TEXT NOT NULL,
  sent_at TEXT,
  last_error TEXT
);

CREATE TABLE IF NOT EXISTS publisher_delivery_log (
  id TEXT PRIMARY KEY NOT NULL,
  post_id TEXT NOT NULL,
  channel TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('sent', 'failed', 'not_configured')),
  detail TEXT,
  created_at TEXT NOT NULL,
  source_system TEXT NOT NULL DEFAULT 'sakina',
  FOREIGN KEY(post_id) REFERENCES publisher_queue(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_publisher_delivery_created
  ON publisher_delivery_log(created_at DESC);

CREATE TABLE IF NOT EXISTS migration_imports (
  id TEXT PRIMARY KEY NOT NULL,
  source_system TEXT NOT NULL,
  source_database TEXT NOT NULL,
  imported_at TEXT NOT NULL,
  record_count INTEGER NOT NULL DEFAULT 0,
  notes TEXT
);

-- Archived identities and membership history. These tables are not queried
-- by entitlement functions and therefore cannot unlock Sakina Plus.

CREATE TABLE IF NOT EXISTS legacy_noor_app_users (
  uid TEXT PRIMARY KEY NOT NULL,
  email TEXT,
  display_name TEXT,
  account_status TEXT NOT NULL,
  role TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  last_seen_at TEXT
);

CREATE TABLE IF NOT EXISTS legacy_noor_memberships (
  uid TEXT PRIMARY KEY NOT NULL,
  plan_code TEXT NOT NULL,
  status TEXT NOT NULL,
  source TEXT NOT NULL,
  started_at TEXT,
  expires_at TEXT,
  revoked_at TEXT,
  revoked_reason TEXT,
  updated_at TEXT NOT NULL,
  updated_by TEXT NOT NULL,
  note TEXT
);

CREATE TABLE IF NOT EXISTS legacy_noor_membership_plans (
  code TEXT PRIMARY KEY NOT NULL,
  name_ar TEXT NOT NULL,
  name_en TEXT NOT NULL,
  description_ar TEXT NOT NULL,
  description_en TEXT NOT NULL,
  billing_cycle TEXT NOT NULL,
  duration_days INTEGER,
  price_cents INTEGER NOT NULL,
  currency TEXT NOT NULL,
  badge_ar TEXT,
  badge_en TEXT,
  features_json TEXT NOT NULL,
  is_active INTEGER NOT NULL,
  sort_order INTEGER NOT NULL,
  updated_at TEXT NOT NULL,
  updated_by TEXT
);

CREATE TABLE IF NOT EXISTS legacy_noor_payment_providers (
  code TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  mode TEXT NOT NULL,
  is_default INTEGER NOT NULL,
  supported_currencies TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  updated_by TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS legacy_noor_payment_transactions (
  id TEXT PRIMARY KEY NOT NULL,
  uid TEXT NOT NULL,
  provider_code TEXT NOT NULL,
  provider_session_id TEXT,
  webhook_event_id TEXT,
  plan_code TEXT NOT NULL,
  amount_cents INTEGER NOT NULL,
  currency TEXT NOT NULL,
  status TEXT NOT NULL,
  raw_status_summary TEXT,
  created_at TEXT NOT NULL,
  verified_at TEXT
);

CREATE TABLE IF NOT EXISTS legacy_noor_membership_audit_logs (
  id TEXT PRIMARY KEY NOT NULL,
  target_uid TEXT NOT NULL,
  actor_uid TEXT NOT NULL,
  actor_role TEXT NOT NULL,
  action TEXT NOT NULL,
  previous_plan TEXT,
  new_plan TEXT,
  previous_status TEXT,
  new_status TEXT,
  previous_expires_at TEXT,
  new_expires_at TEXT,
  reason TEXT,
  metadata_json TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS legacy_noor_user_cloud_sync (
  uid TEXT PRIMARY KEY NOT NULL,
  schema_version INTEGER NOT NULL,
  payload_json TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS legacy_noor_site_metrics (
  metric TEXT PRIMARY KEY NOT NULL,
  value INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS legacy_noor_site_reviews (
  id TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  rating INTEGER NOT NULL,
  comment TEXT NOT NULL,
  status TEXT NOT NULL,
  created_at TEXT NOT NULL,
  moderated_at TEXT,
  moderated_by TEXT
);
