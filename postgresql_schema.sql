-- NetScan PostgreSQL schema. Create this database from scratch with this file.
-- This script is idempotent and does not migrate legacy JSON files.

BEGIN;

-- =====================================================================
-- USERS
-- Cuenta, perfil y una sola sesión activa por usuario.
-- password_hash contiene el resultado de scrypt; nunca la contraseña original.
-- reset_token guarda temporalmente el hash del token, con fecha de vencimiento.
-- session_token_hash permite una única sesión activa por cuenta.
-- =====================================================================
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY,
  email VARCHAR(254) NOT NULL,
  normalized_email VARCHAR(254) NOT NULL UNIQUE,
  first_name VARCHAR(40) NOT NULL,
  last_name VARCHAR(80) NOT NULL,
  display_name VARCHAR(40),
  birth_date DATE NOT NULL,
  photo_uri TEXT,
  password_salt VARCHAR(64) NOT NULL,
  password_hash VARCHAR(128) NOT NULL,
  session_token_hash CHAR(64),
  session_expires_at TIMESTAMPTZ,
  reset_token VARCHAR(128),
  reset_token_expires_at TIMESTAMPTZ,
  terms_accepted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK ((session_token_hash IS NULL) = (session_expires_at IS NULL)),
  CHECK ((reset_token IS NULL) = (reset_token_expires_at IS NULL))
);

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS session_token_hash CHAR(64),
  ADD COLUMN IF NOT EXISTS session_expires_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS reset_token VARCHAR(128),
  ADD COLUMN IF NOT EXISTS reset_token_expires_at TIMESTAMPTZ;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_session_token_hash
  ON users (session_token_hash) WHERE session_token_hash IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_users_reset_token
  ON users (reset_token) WHERE reset_token IS NOT NULL;

-- =====================================================================
-- WIFI_CAPTURES
-- Cada captura o medición recibida desde la app, sin reemplazar historial.
-- user_id identifica al propietario autenticado que la generó.
-- =====================================================================
CREATE TABLE IF NOT EXISTS wifi_captures (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  source TEXT NOT NULL CHECK (source IN ('android-wifi-scan', 'android-wifi-measurement')),
  connected BOOLEAN NOT NULL,
  captured_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  current_connection JSONB,
  measurement JSONB NOT NULL DEFAULT '{}'::JSONB,
  network_count INTEGER NOT NULL DEFAULT 0 CHECK (network_count >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (current_connection IS NULL OR jsonb_typeof(current_connection) = 'object'),
  CHECK (jsonb_typeof(measurement) = 'object')
);

-- Allows this bootstrap schema to be re-applied to the earlier local schema.
-- Existing rows stay ownerless and must not be returned by authenticated queries.
ALTER TABLE wifi_captures
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES users (id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_wifi_captures_latest
  ON wifi_captures (captured_at DESC);

CREATE INDEX IF NOT EXISTS idx_wifi_captures_user_latest
  ON wifi_captures (user_id, captured_at DESC);

-- =====================================================================
-- WIFI_NETWORKS
-- Redes encontradas por una captura; la propiedad se hereda de wifi_captures.
-- =====================================================================
CREATE TABLE IF NOT EXISTS wifi_networks (
  id UUID PRIMARY KEY,
  capture_id UUID NOT NULL REFERENCES wifi_captures (id) ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position >= 0),
  ssid VARCHAR(64),
  bssid VARCHAR(17),
  security VARCHAR(80),
  frequency_mhz INTEGER NOT NULL CHECK (frequency_mhz BETWEEN 2400 AND 7125),
  channel SMALLINT CHECK (channel IS NULL OR channel BETWEEN 1 AND 233),
  signal_dbm SMALLINT NOT NULL CHECK (signal_dbm BETWEEN -126 AND 0),
  band VARCHAR(16) NOT NULL,
  UNIQUE (capture_id, position)
);

CREATE INDEX IF NOT EXISTS idx_wifi_networks_capture_band_channel
  ON wifi_networks (capture_id, band, channel);

-- =====================================================================
-- LOCAL_ANALYSES
-- Resultado calculado localmente por la app y guardado con su captura.
-- =====================================================================
CREATE TABLE IF NOT EXISTS local_analyses (
  capture_id UUID PRIMARY KEY REFERENCES wifi_captures (id) ON DELETE CASCADE,
  result JSONB NOT NULL CHECK (jsonb_typeof(result) = 'object'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =====================================================================
-- CHANNEL_ANALYSES
-- Resultado de canales calculado por la app y guardado con su captura.
-- =====================================================================
CREATE TABLE IF NOT EXISTS channel_analyses (
  capture_id UUID PRIMARY KEY REFERENCES wifi_captures (id) ON DELETE CASCADE,
  result JSONB NOT NULL CHECK (jsonb_typeof(result) = 'object'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =====================================================================
-- DEVICE_SCANS
-- Historial de escaneos LAN realizados por la app, con su propietario.
-- Cada envío crea una fila nueva.
-- =====================================================================
CREATE TABLE IF NOT EXISTS device_scans (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  captured_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  device_count INTEGER NOT NULL DEFAULT 0 CHECK (device_count >= 0)
);

ALTER TABLE device_scans
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES users (id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_device_scans_latest
  ON device_scans (captured_at DESC);

CREATE INDEX IF NOT EXISTS idx_device_scans_user_latest
  ON device_scans (user_id, captured_at DESC);

-- =====================================================================
-- DETECTED_DEVICES
-- Dispositivos encontrados en un escaneo: IP, nombre, puertos y gateway.
-- La propiedad se obtiene desde device_scans.
-- =====================================================================
CREATE TABLE IF NOT EXISTS detected_devices (
  id UUID PRIMARY KEY,
  scan_id UUID NOT NULL REFERENCES device_scans (id) ON DELETE CASCADE,
  ip INET NOT NULL,
  name VARCHAR(255) NOT NULL,
  ports INTEGER[] NOT NULL DEFAULT ARRAY[]::INTEGER[],
  is_gateway BOOLEAN NOT NULL DEFAULT FALSE,
  UNIQUE (scan_id, ip),
  CHECK (
    array_position(ports, NULL) IS NULL
    AND 1 <= ALL (ports)
    AND 65535 >= ALL (ports)
  )
);

CREATE INDEX IF NOT EXISTS idx_detected_devices_scan_ip
  ON detected_devices (scan_id, ip);

CREATE INDEX IF NOT EXISTS idx_detected_devices_name
  ON detected_devices (LOWER(name));

COMMIT;
