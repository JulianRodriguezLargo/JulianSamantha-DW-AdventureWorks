-- =====================================================================
-- JulianSamantha - Usuario de solo lectura (opcional)
-- 11_usuario_lectura.sql
-- Crea "lector_bi" para conectar Power BI o revisar la bodega sin poder
-- modificarla. Ejecutar en pgAdmin conectado a la base juliansamantha
-- como postgres.
-- ANTES de ejecutar: reemplazar <CLAVE_DE_PRUEBA> por una clave elegida
-- localmente. No guardar claves reales en este archivo.
-- =====================================================================
CREATE ROLE lector_bi LOGIN PASSWORD '<CLAVE_DE_PRUEBA>';
GRANT CONNECT ON DATABASE juliansamantha TO lector_bi;
GRANT USAGE ON SCHEMA public TO lector_bi;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO lector_bi;

-- Comprobacion: debe devolver 7 filas con privilegio SELECT
SELECT table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'lector_bi'
ORDER BY table_name;
