# Base de datos PostgreSQL de NetScan

`postgresql_schema.sql` define las cuentas y los datos de red desde cero. No inicia PostgreSQL ni Docker ni migra las cuentas del antiguo archivo JSON.

## Tablas

| Tabla | Función |
| --- | --- |
| `users` | Cuenta, fecha de nacimiento (`DATE`), perfil, hash/salt de contraseña, hash y vencimiento de la única sesión activa, y campos opcionales para recuperación temporal. |
| `wifi_captures` | Cada captura o medición Wi-Fi recibida de la app, asociada al usuario autenticado. |
| `wifi_networks` | Redes encontradas en una captura; su propietario se obtiene desde esta. |
| `local_analyses` | Resultado calculado en el teléfono y enviado junto con la captura. |
| `channel_analyses` | Resultado del análisis de canales calculado por la app. |
| `device_scans` | Cada envío del escaneo de dispositivos, asociado al usuario. Cada envío crea un registro nuevo. |
| `detected_devices` | Dispositivos, IP, puertos y gateway pertenecientes a un escaneo. |

Las capturas y escaneos se acumulan como historial. El backend filtra las consultas por el usuario autenticado y no acepta el ID de usuario enviado por la app como autoridad. Los análisis locales y de canales, las redes y los dispositivos pertenecen a su captura o escaneo.

Los campos `session_token_hash` y `session_expires_at` guardan una sola sesión activa por cuenta. Un nuevo inicio de sesión reemplaza la anterior y cerrar sesión borra esos campos. Los ajustes de tema y notificaciones se guardan en el dispositivo, no en PostgreSQL.

Los campos `reset_token` y `reset_token_expires_at` guardan el hash y vencimiento del token temporal. La solicitud busca el correo en `users`; solo una cuenta existente puede generar un token. El token vence a los 10 minutos y se borra después de cambiar la contraseña. El backend no tiene un proveedor de correo: el token solo se entrega en desarrollo local; en producción el flujo queda bloqueado hasta configurar correo.

El SQL puede volver a aplicarse sobre el esquema Wi-Fi anterior. Los registros previos sin propietario quedan con `user_id = NULL`; no deben mostrarse a ninguna cuenta ni atribuirse por suposición. No se borran automáticamente las tablas `user_preferences` o `user_sessions` que pudieran existir en una base previa; dejan de formar parte del esquema nuevo.

## Configuración local

Configura `DATABASE_URL` en `Backend/.env` y, desde la carpeta `Backend`, aplica el esquema cuando estés listo:

```powershell
npm run db:setup -- "C:\N\Base de datos\postgresql_schema.sql"
```

También puedes usar `docker-compose.db.yml`; esta actualización no inicia ni modifica contenedores.

## Seed opcional

`postgresql_seed.sql` contiene datos sintéticos. Crea la cuenta local `demo@netscan.local` con contraseña `netscan-demo-password`; úsala solo para probar en una base local.
