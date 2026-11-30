-- Optional development-only sample data. Run after postgresql_schema.sql.
-- These fixed IDs and invented network values are safe to re-run.

BEGIN;

-- Demo-only account; do not use this fixed test password outside a local database.
INSERT INTO users (
  id, email, normalized_email, first_name, last_name, birth_date,
  password_salt, password_hash, terms_accepted_at
) VALUES (
  '00000000-0000-4000-8000-000000000001',
  'demo@netscan.local',
  'demo@netscan.local',
  'Cuenta',
  'de prueba',
  '2000-01-01',
  'netscan-seed-only',
  'bc70d804b29cabaccb989513a68cf754e5ae6a164f7600921d9e069582e58a02ae739854bae42ca218be37949c5f0817aa65fdc951d096838ee07fdcc8e90540',
  NOW()
) ON CONFLICT (id) DO NOTHING;

INSERT INTO wifi_captures (
  id, user_id, source, connected, captured_at, current_connection, measurement, network_count
) VALUES (
  '10000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000001',
  'android-wifi-scan',
  TRUE,
  NOW(),
  '{"bssid":"AA:BB:CC:DD:EE:01","frequencyMhz":2412,"band":"2.4 GHz","channel":1}'::JSONB,
  '{"connected":true,"signalDbm":-48,"frequencyMhz":2412}'::JSONB,
  3
) ON CONFLICT (id) DO NOTHING;

INSERT INTO local_analyses (capture_id, result) VALUES (
  '10000000-0000-4000-8000-000000000001',
  '{"connected":true,"signal":{"dbm":-48,"quality":"excellent"},"frequencyMhz":2412,"band":"2.4 GHz","security":{"status":"not_assessed","message":"Dato de ejemplo"},"recommendations":[]}'::JSONB
) ON CONFLICT (capture_id) DO NOTHING;

INSERT INTO channel_analyses (capture_id, result) VALUES (
  '10000000-0000-4000-8000-000000000001',
  '{"band":"2.4 GHz","currentChannel":1,"recommendedChannel":1,"channels":[{"channel":1,"overlappingNetworkCount":0},{"channel":6,"overlappingNetworkCount":1},{"channel":11,"overlappingNetworkCount":1}]}'::JSONB
) ON CONFLICT (capture_id) DO NOTHING;

INSERT INTO wifi_networks (
  id, capture_id, position, ssid, bssid, security, frequency_mhz, channel, signal_dbm, band
) VALUES
  ('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 0, 'NetScan-Demo', 'AA:BB:CC:DD:EE:01', 'WPA2 Personal', 2412, 1, -48, '2.4 GHz'),
  ('20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 1, 'Vecina-6', 'AA:BB:CC:DD:EE:06', 'WPA3 Personal', 2437, 6, -64, '2.4 GHz'),
  ('20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 2, 'Vecina-11', 'AA:BB:CC:DD:EE:11', 'Abierta', 2462, 11, -78, '2.4 GHz')
ON CONFLICT (id) DO NOTHING;

INSERT INTO device_scans (id, user_id, captured_at, device_count) VALUES (
  '30000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000001', NOW(), 2
) ON CONFLICT (id) DO NOTHING;

INSERT INTO detected_devices (id, scan_id, ip, name, ports, is_gateway) VALUES
  ('40000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', '192.168.1.12', 'Laptop de prueba', ARRAY[80, 443]::INTEGER[], FALSE),
  ('40000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000001', '192.168.1.1', 'Router de prueba', ARRAY[80, 443]::INTEGER[], TRUE)
ON CONFLICT (id) DO NOTHING;

COMMIT;
