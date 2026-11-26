-- =====================================================================
-- 03_verificar_esquema.sql
-- Motor:        PostgreSQL 18
-- Herramienta:  pgAdmin 4 (Query Tool) o psql
-- Conectado a:  base "juliansamantha"
-- Propósito:    comprobar tablas, columnas, claves, relaciones e índices
--               después de ejecutar 02_crear_tablas.sql. Solo lectura.
-- Sustituir:    nada
-- =====================================================================

-- 1) Las 7 tablas y su número de columnas (esperado: 7 tablas)
--    dimtiempo 7 | dimproducto 6 | dimcliente 5 | dimterritorio 6
--    dimvendedor 4 | dimpromocion 6 | hechosventas 17
SELECT table_name AS tabla, COUNT(*) AS columnas
FROM information_schema.columns
WHERE table_schema = 'public'
GROUP BY table_name
ORDER BY table_name;

-- 2) Restricciones por tabla (PRIMARY KEY, UNIQUE, FOREIGN KEY)
--    Esperado: 7 PK, 7 UNIQUE, 6 FK
SELECT tc.table_name      AS tabla,
       tc.constraint_type AS tipo,
       tc.constraint_name AS restriccion
FROM information_schema.table_constraints tc
WHERE tc.table_schema = 'public'
  AND tc.constraint_type IN ('PRIMARY KEY', 'UNIQUE', 'FOREIGN KEY')
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;

-- 3) Relaciones: columna de hechos -> dimensión referenciada (esperado: 6 filas)
SELECT con.conname                 AS restriccion,
       con.conrelid::regclass      AS tabla_hechos,
       con.confrelid::regclass     AS dimension,
       pg_get_constraintdef(con.oid) AS definicion
FROM pg_constraint con
WHERE con.contype = 'f'
ORDER BY con.conname;

-- 4) Claves sustitutas autoincrementales (esperado: 6 columnas identity;
--    FechaKey NO debe aparecer)
SELECT table_name AS tabla, column_name AS columna, identity_generation
FROM information_schema.columns
WHERE table_schema = 'public' AND is_identity = 'YES'
ORDER BY table_name;

-- 5) Indices de la tabla de hechos (esperado: 6 ix_ + pk + uq)
SELECT indexname AS indice, indexdef AS definicion
FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'hechosventas'
ORDER BY indexname;

-- 6) Todas las tablas vacías antes de la primera carga (esperado: 0 en todas)
SELECT 'dimtiempo' AS tabla, COUNT(*) AS filas FROM DimTiempo
UNION ALL SELECT 'dimproducto',   COUNT(*) FROM DimProducto
UNION ALL SELECT 'dimcliente',    COUNT(*) FROM DimCliente
UNION ALL SELECT 'dimterritorio', COUNT(*) FROM DimTerritorio
UNION ALL SELECT 'dimvendedor',   COUNT(*) FROM DimVendedor
UNION ALL SELECT 'dimpromocion',  COUNT(*) FROM DimPromocion
UNION ALL SELECT 'hechosventas',  COUNT(*) FROM HechosVentas;
