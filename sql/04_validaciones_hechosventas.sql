-- =====================================================================
-- JulianSamantha - Bodega de ventas AdventureWorks (PostgreSQL)
-- 04_validaciones_hechosventas.sql
-- Validacion de la carga de HechosVentas contra los totales de control
-- obtenidos en SQL Server (AdventureWorks2022).
-- Uso: pgAdmin, base juliansamantha. Seleccionar UNA consulta y pulsar F5.
-- =====================================================================

-- V1) Conteos y sumas a nivel de linea
--     Esperado: 121317 | 31465 | 121317 | 274914 | 109846381.399888 | 9371903.626388
SELECT COUNT(*)                          AS lineas,
       COUNT(DISTINCT numeropedido)      AS pedidos,
       COUNT(DISTINCT numerolineapedido) AS lineas_distintas,
       SUM(cantidad)                     AS unidades,
       SUM(lineatotal)                   AS ventas_linea,
       SUM(margen)                       AS margen
FROM hechosventas;

-- V2) Medidas semi-aditivas: un valor por pedido
--     Esperado: 31465 | 109846381.4039 | 123216786.1159
SELECT COUNT(*)            AS pedidos,
       SUM(subtotalpedido) AS subtotal_pedidos,
       SUM(totalpedido)    AS total_pedidos
FROM (SELECT numeropedido,
             MAX(subtotalpedido) AS subtotalpedido,
             MAX(totalpedido)    AS totalpedido
      FROM hechosventas
      GROUP BY numeropedido) p;

-- V3) Integridad: cada linea encuentra sus 6 dimensiones
--     Esperado: 121317
SELECT COUNT(*) AS lineas_con_las_6_dimensiones
FROM hechosventas h
JOIN dimtiempo     t ON t.fechakey      = h.fechakey
JOIN dimproducto   p ON p.productokey   = h.productokey
JOIN dimcliente    c ON c.clientekey    = h.clientekey
JOIN dimterritorio r ON r.territoriokey = h.territoriokey
JOIN dimvendedor   v ON v.vendedorkey   = h.vendedorkey
JOIN dimpromocion  m ON m.promocionkey  = h.promocionkey;

-- V4) Ventas sin vendedor (fila -1)
--     Esperado: 60398 lineas | 27659 pedidos
SELECT COUNT(*) AS lineas, COUNT(DISTINCT numeropedido) AS pedidos
FROM hechosventas
WHERE vendedorkey = -1;

-- V5) Duplicados por linea de pedido
--     Esperado: 0 filas
SELECT numerolineapedido, COUNT(*)
FROM hechosventas
GROUP BY numerolineapedido
HAVING COUNT(*) > 1;

-- V6) Distribucion de descuentos
--     Esperado: 0.00=118035, 0.02=1310, 0.05=606, 0.10=178, 0.15=590,
--               0.20=231, 0.30=61, 0.35=137, 0.40=169
SELECT descuentounitario, COUNT(*) AS lineas
FROM hechosventas
GROUP BY descuentounitario
ORDER BY descuentounitario;

-- V7) Lineas por territorio (TerritoryID)
--     Esperado: 1=16865, 2=5836, 3=5832, 4=25644, 5=5976,
--               6=19064, 7=9088, 8=7528, 9=15058, 10=10426
SELECT r.territoryid, COUNT(*) AS lineas
FROM hechosventas h
JOIN dimterritorio r ON r.territoriokey = h.territoriokey
GROUP BY r.territoryid
ORDER BY r.territoryid;
