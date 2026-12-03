BEGIN;

CREATE TABLE IF NOT EXISTS analysis_runs (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  started_at TIMESTAMPTZ NOT NULL,
  completed_at TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('completed', 'partial', 'failed')),
  wifi_status TEXT NOT NULL CHECK (wifi_status IN ('completed', 'partial', 'failed')),
  device_status TEXT NOT NULL CHECK (device_status IN ('completed', 'partial', 'failed')),
  errors JSONB NOT NULL DEFAULT '{}'::JSONB CHECK (jsonb_typeof(errors) = 'object')
);

ALTER TABLE wifi_captures
  ADD COLUMN IF NOT EXISTS analysis_run_id UUID REFERENCES analysis_runs (id) ON DELETE CASCADE;

ALTER TABLE device_scans
  ADD COLUMN IF NOT EXISTS analysis_run_id UUID REFERENCES analysis_runs (id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_analysis_runs_user_latest
  ON analysis_runs (user_id, started_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS idx_wifi_captures_analysis_run
  ON wifi_captures (analysis_run_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_device_scans_analysis_run
  ON device_scans (analysis_run_id);

COMMIT;
