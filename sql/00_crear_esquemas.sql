-- =============================================================
-- 00_crear_esquemas.sql
-- Ejecutar conectado a la base de datos "olist".
-- (Primero crea la base: CREATE DATABASE olist;  conectado a "postgres")
--
-- raw   : los CSV de Olist tal cual llegan
-- clean : datos limpios y con tipos correctos (Semana 1, sesión 3)
-- dw    : modelo estrella para Power BI (Semana 3)
-- =============================================================

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS clean;
CREATE SCHEMA IF NOT EXISTS dw;

-- Comprobación: deberías ver los tres esquemas
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name IN ('raw', 'clean', 'dw');
