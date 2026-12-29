-- Sakina staging compatibility layer for the existing Noor website/admin Pages Functions.
-- Copies the already-imported legacy snapshot into the original table names expected by
-- the reused dashboard and Pages Functions. Source legacy_* tables remain untouched.
-- Apply only to the Sakina staging D1 database.

CREATE TABLE IF NOT EXISTS app_users (
  uid TEXT PRIMARY KEY NOT NULL,
  email TEXT,
  display_name TEXT,
  account_status TEXT NOT NULL DEFAULT 'active'
    CHECK (account_status IN ('active', 'disabled')),
  role TEXT NOT NULL DEFAULT 'user'
    CHECK (role IN ('user', 'admin')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  last_seen_at TEXT
);

CREATE TABLE IF NOT EXISTS membership_audit_logs (
  id TEXT PRIMARY KEY NOT NULL,
  target_uid TEXT NOT NULL,
  actor_uid TEXT NOT NULL,
  actor_role TEXT NOT NULL
    CHECK (actor_role IN ('admin', 'system', 'webhook', 'user')),
  action TEXT NOT NULL
    CHECK (action IN (
      'grant', 'extend', 'revoke', 'expire_sync',
      'account_disabled', 'account_enabled', 'plan_updated', 'payment_blocked'
    )),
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

CREATE TABLE IF NOT EXISTS membership_plans (
  code TEXT PRIMARY KEY NOT NULL
    CHECK (code IN ('free', 'monthly', 'yearly', 'lifetime')),
  name_ar TEXT NOT NULL,
  name_en TEXT NOT NULL,
  description_ar TEXT NOT NULL,
  description_en TEXT NOT NULL,
  billing_cycle TEXT NOT NULL
    CHECK (billing_cycle IN ('free', 'monthly', 'yearly', 'lifetime')),
  duration_days INTEGER CHECK (duration_days IS NULL OR duration_days > 0),
  price_cents INTEGER NOT NULL DEFAULT 0 CHECK (price_cents >= 0),
  currency TEXT NOT NULL DEFAULT 'USD' CHECK (length(currency) = 3),
  badge_ar TEXT,
  badge_en TEXT,
  features_json TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  sort_order INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  updated_by TEXT
);

CREATE TABLE IF NOT EXISTS memberships (
  uid TEXT PRIMARY KEY NOT NULL REFERENCES app_users(uid) ON DELETE CASCADE,
  plan_code TEXT NOT NULL DEFAULT 'free'
    CHECK (plan_code IN ('free', 'monthly', 'yearly', 'lifetime')),
  status TEXT NOT NULL DEFAULT 'free'
    CHECK (status IN ('free', 'active', 'expired', 'revoked')),
  source TEXT NOT NULL DEFAULT 'system'
    CHECK (source IN ('system', 'admin_manual', 'payment_webhook', 'promo')),
  started_at TEXT,
  expires_at TEXT,
  revoked_at TEXT,
  revoked_reason TEXT,
  updated_at TEXT NOT NULL,
  updated_by TEXT NOT NULL DEFAULT 'system',
  note TEXT
);

CREATE TABLE IF NOT EXISTS payment_providers (
  code TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  mode TEXT NOT NULL DEFAULT 'disabled'
    CHECK (mode IN ('disabled', 'sandbox', 'live')),
  is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
  supported_currencies TEXT NOT NULL DEFAULT '["USD","EUR","TRY"]',
  updated_at TEXT NOT NULL,
  updated_by TEXT NOT NULL DEFAULT 'system'
);

CREATE TABLE IF NOT EXISTS payment_transactions (
  id TEXT PRIMARY KEY NOT NULL,
  uid TEXT NOT NULL,
  provider_code TEXT NOT NULL,
  provider_session_id TEXT,
  webhook_event_id TEXT,
  plan_code TEXT NOT NULL CHECK (plan_code IN ('monthly', 'yearly', 'lifetime')),
  amount_cents INTEGER NOT NULL CHECK (amount_cents >= 0),
  currency TEXT NOT NULL CHECK (length(currency) = 3),
  status TEXT NOT NULL
    CHECK (status IN ('disabled_rejected', 'pending', 'verified', 'failed', 'refunded', 'canceled')),
  raw_status_summary TEXT,
  created_at TEXT NOT NULL,
  verified_at TEXT
);

CREATE TABLE IF NOT EXISTS site_metrics (
  metric TEXT PRIMARY KEY NOT NULL,
  value INTEGER NOT NULL DEFAULT 0 CHECK (value >= 0)
);

CREATE TABLE IF NOT EXISTS site_reviews (
  id TEXT PRIMARY KEY NOT NULL,
  display_name TEXT NOT NULL,
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT NOT NULL CHECK (length(comment) BETWEEN 12 AND 400),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at TEXT NOT NULL,
  moderated_at TEXT,
  moderated_by TEXT
);

CREATE TABLE IF NOT EXISTS user_cloud_sync (
  uid TEXT PRIMARY KEY NOT NULL REFERENCES app_users(uid) ON DELETE CASCADE,
  schema_version INTEGER NOT NULL DEFAULT 1,
  payload_json TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

INSERT OR IGNORE INTO app_users
  (uid,email,display_name,account_status,role,created_at,updated_at,last_seen_at)
SELECT uid,email,display_name,account_status,role,created_at,updated_at,last_seen_at
FROM legacy_noor_app_users;

INSERT OR IGNORE INTO membership_plans
  (code,name_ar,name_en,description_ar,description_en,billing_cycle,duration_days,
   price_cents,currency,badge_ar,badge_en,features_json,is_active,sort_order,updated_at,updated_by)
SELECT code,name_ar,name_en,description_ar,description_en,billing_cycle,duration_days,
       price_cents,currency,badge_ar,badge_en,features_json,is_active,sort_order,updated_at,updated_by
FROM legacy_noor_membership_plans;

INSERT OR IGNORE INTO memberships
  (uid,plan_code,status,source,started_at,expires_at,revoked_at,revoked_reason,updated_at,updated_by,note)
SELECT uid,plan_code,status,source,started_at,expires_at,revoked_at,revoked_reason,updated_at,updated_by,note
FROM legacy_noor_memberships;

INSERT OR IGNORE INTO membership_audit_logs
  (id,target_uid,actor_uid,actor_role,action,previous_plan,new_plan,previous_status,new_status,
   previous_expires_at,new_expires_at,reason,metadata_json,created_at)
SELECT id,target_uid,actor_uid,actor_role,action,previous_plan,new_plan,previous_status,new_status,
       previous_expires_at,new_expires_at,reason,metadata_json,created_at
FROM legacy_noor_membership_audit_logs;

INSERT OR IGNORE INTO payment_providers
  (code,display_name,mode,is_default,supported_currencies,updated_at,updated_by)
SELECT code,display_name,mode,is_default,supported_currencies,updated_at,updated_by
FROM legacy_noor_payment_providers;

INSERT OR IGNORE INTO payment_transactions
  (id,uid,provider_code,provider_session_id,webhook_event_id,plan_code,amount_cents,currency,status,
   raw_status_summary,created_at,verified_at)
SELECT id,uid,provider_code,provider_session_id,webhook_event_id,plan_code,amount_cents,currency,status,
       raw_status_summary,created_at,verified_at
FROM legacy_noor_payment_transactions;

INSERT OR IGNORE INTO site_metrics(metric,value)
SELECT metric,value FROM legacy_noor_site_metrics;

INSERT OR IGNORE INTO site_reviews
  (id,display_name,rating,comment,status,created_at,moderated_at,moderated_by)
SELECT id,display_name,rating,comment,status,created_at,moderated_at,moderated_by
FROM legacy_noor_site_reviews;

INSERT OR IGNORE INTO user_cloud_sync
  (uid,schema_version,payload_json,updated_at)
SELECT uid,schema_version,payload_json,updated_at
FROM legacy_noor_user_cloud_sync;

CREATE INDEX IF NOT EXISTS idx_app_users_email ON app_users(email);
CREATE INDEX IF NOT EXISTS idx_app_users_status ON app_users(account_status);
CREATE INDEX IF NOT EXISTS idx_audit_created ON membership_audit_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_target_created ON membership_audit_logs(target_uid, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_memberships_expires ON memberships(expires_at);
CREATE INDEX IF NOT EXISTS idx_memberships_plan_status ON memberships(plan_code, status);
CREATE UNIQUE INDEX IF NOT EXISTS idx_payment_tx_provider_session
  ON payment_transactions(provider_code, provider_session_id)
  WHERE provider_session_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_payment_tx_uid_created
  ON payment_transactions(uid, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS idx_payment_tx_webhook_event
  ON payment_transactions(provider_code, webhook_event_id)
  WHERE webhook_event_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_site_reviews_status_created
  ON site_reviews(status, created_at DESC);
