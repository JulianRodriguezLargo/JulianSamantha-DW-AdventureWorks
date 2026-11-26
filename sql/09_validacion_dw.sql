-- =====================================================================
-- JulianSamantha - Validacion del DW (PostgreSQL)
-- 09_validacion_dw.sql
-- Parte 3 de la guia: metricas del DW para comparar con la OLTP
-- (10_validacion_oltp_sqlserver.sql) y control de claves huerfanas.
-- Uso: pgAdmin, base juliansamantha. Seleccionar UNA consulta y pulsar F5.
-- =====================================================================

-- D1) Conteo de hechos, pedidos y suma de importes
--     Esperado: 121317 | 31465 | 109846381.399888
SELECT COUNT(*)                     AS lineas,
       COUNT(DISTINCT numeropedido) AS pedidos,
       SUM(lineatotal)              AS ventas
FROM hechosventas;

-- D2) Claves huerfanas: hechos sin pareja en cada dimension
--     Esperado: 0 en las 6 filas
SELECT 'dimtiempo' AS dimension, COUNT(*) AS huerfanas
FROM hechosventas h LEFT JOIN dimtiempo d ON d.fechakey = h.fechakey WHERE d.fechakey IS NULL
UNION ALL
SELECT 'dimproducto', COUNT(*)
FROM hechosventas h LEFT JOIN dimproducto d ON d.productokey = h.productokey WHERE d.productokey IS NULL
UNION ALL
SELECT 'dimcliente', COUNT(*)
FROM hechosventas h LEFT JOIN dimcliente d ON d.clientekey = h.clientekey WHERE d.clientekey IS NULL
UNION ALL
SELECT 'dimterritorio', COUNT(*)
FROM hechosventas h LEFT JOIN dimterritorio d ON d.territoriokey = h.territoriokey WHERE d.territoriokey IS NULL
UNION ALL
SELECT 'dimvendedor', COUNT(*)
FROM hechosventas h LEFT JOIN dimvendedor d ON d.vendedorkey = h.vendedorkey WHERE d.vendedorkey IS NULL
UNION ALL
SELECT 'dimpromocion', COUNT(*)
FROM hechosventas h LEFT JOIN dimpromocion d ON d.promocionkey = h.promocionkey WHERE d.promocionkey IS NULL;

-- D3) Margen total (para comparar con la OLTP)
--     Esperado: 9371903.626388
SELECT SUM(lineatotal - cantidad * costoestandarunitario) AS margen
FROM hechosventas;
