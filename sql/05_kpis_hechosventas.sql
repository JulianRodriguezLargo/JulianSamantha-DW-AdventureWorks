-- =====================================================================
-- JulianSamantha - Bodega de ventas AdventureWorks (PostgreSQL)
-- 05_kpis_hechosventas.sql
-- Consultas KPI que responden las 8 preguntas de negocio del taller 1.
--
-- Uso: pgAdmin, base juliansamantha. Seleccionar UNA consulta y pulsar F5.
-- Solo lectura: ninguna consulta modifica datos.
--
-- Reglas de medidas aplicadas (taller, seccion 3.3):
--   * Aditivas (cantidad, lineatotal, margen): SUM directo a nivel de linea.
--   * No aditivas (preciounitario, descuentounitario): se promedian o se
--     recalculan; nunca se suman.
--   * Semi-aditivas (subtotalpedido, totalpedido): se repiten en cada linea
--     del pedido. Se toma UN valor por pedido (GROUP BY numeropedido)
--     antes de sumar o promediar.
--   * Ventas = SUM(lineatotal). No incluye impuestos ni flete.
--   * Margen usa el costo estandar ACTUAL del producto (no historico).
--   * Vendedor -1 = "Sin vendedor" (ventas en linea). Se muestra aparte.
--   * Los datos cubren 31-may-2011 a 30-jun-2014: 2011 y 2014 son
--     anios parciales. Para YoY se incluye una comparacion de periodo
--     equivalente (enero-junio).
-- =====================================================================


-- =====================================================================
-- P1. Evolucion mensual y anual de las ventas
-- =====================================================================

-- P1a) Mensual
SELECT t.anio,
       t.mes,
       t.nombremes,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       SUM(h.cantidad)                AS unidades,
       ROUND(SUM(h.lineatotal), 2)    AS ventas
FROM hechosventas h
JOIN dimtiempo t ON t.fechakey = h.fechakey
GROUP BY t.anio, t.mes, t.nombremes
ORDER BY t.anio, t.mes;

-- P1b) Anual, con variacion frente al anio anterior
SELECT anio,
       meses_con_ventas,
       pedidos,
       ventas,
       ROUND(100.0 * (ventas - LAG(ventas) OVER (ORDER BY anio))
             / NULLIF(LAG(ventas) OVER (ORDER BY anio), 0), 2) AS variacion_pct
FROM (SELECT t.anio,
             COUNT(DISTINCT t.mes)          AS meses_con_ventas,
             COUNT(DISTINCT h.numeropedido) AS pedidos,
             ROUND(SUM(h.lineatotal), 2)    AS ventas
      FROM hechosventas h
      JOIN dimtiempo t ON t.fechakey = h.fechakey
      GROUP BY t.anio) a
ORDER BY anio;


-- =====================================================================
-- P2. Productos que mas venden (por ingresos y por unidades)
-- =====================================================================

-- P2a) Top 10 por ingresos
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       p.nombreproducto,
       p.categoria,
       SUM(h.cantidad)             AS unidades,
       ROUND(SUM(h.lineatotal), 2) AS ventas
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.productokey, p.nombreproducto, p.categoria
ORDER BY ventas DESC
LIMIT 10;

-- P2b) Top 10 por unidades
SELECT RANK() OVER (ORDER BY SUM(h.cantidad) DESC) AS puesto,
       p.nombreproducto,
       p.categoria,
       SUM(h.cantidad)             AS unidades,
       ROUND(SUM(h.lineatotal), 2) AS ventas
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.productokey, p.nombreproducto, p.categoria
ORDER BY unidades DESC
LIMIT 10;


-- =====================================================================
-- P3. Ventas por territorio y crecimiento anio contra anio (YoY)
-- =====================================================================

-- P3a) Ventas por territorio y anio, con YoY sobre anios completos
SELECT territorio,
       pais,
       anio,
       ventas,
       ROUND(100.0 * (ventas - LAG(ventas) OVER w)
             / NULLIF(LAG(ventas) OVER w, 0), 2) AS yoy_pct
FROM (SELECT r.nombreterritorio          AS territorio,
             r.nombrepais                AS pais,
             t.anio,
             ROUND(SUM(h.lineatotal), 2) AS ventas
      FROM hechosventas h
      JOIN dimterritorio r ON r.territoriokey = h.territoriokey
      JOIN dimtiempo     t ON t.fechakey      = h.fechakey
      GROUP BY r.nombreterritorio, r.nombrepais, t.anio) x
WINDOW w AS (PARTITION BY territorio ORDER BY anio)
ORDER BY territorio, anio;

-- P3b) YoY comparable: enero-junio 2014 frente a enero-junio 2013
SELECT r.nombreterritorio AS territorio,
       ROUND(SUM(CASE WHEN t.anio = 2013 THEN h.lineatotal ELSE 0 END), 2) AS ventas_ene_jun_2013,
       ROUND(SUM(CASE WHEN t.anio = 2014 THEN h.lineatotal ELSE 0 END), 2) AS ventas_ene_jun_2014,
       ROUND(100.0 * (SUM(CASE WHEN t.anio = 2014 THEN h.lineatotal ELSE 0 END)
                    - SUM(CASE WHEN t.anio = 2013 THEN h.lineatotal ELSE 0 END))
             / NULLIF(SUM(CASE WHEN t.anio = 2013 THEN h.lineatotal ELSE 0 END), 0), 2) AS yoy_pct
FROM hechosventas h
JOIN dimterritorio r ON r.territoriokey = h.territoriokey
JOIN dimtiempo     t ON t.fechakey      = h.fechakey
WHERE t.anio IN (2013, 2014)
  AND t.mes BETWEEN 1 AND 6
GROUP BY r.nombreterritorio
ORDER BY yoy_pct DESC;


-- =====================================================================
-- P4. Ticket promedio por cliente y por territorio
--     Ticket = valor de un pedido (subtotalpedido, semi-aditiva).
--     Primero se toma un valor por pedido; luego se promedia.
-- =====================================================================

-- P4a) Por territorio
WITH pedidos AS (
    SELECT numeropedido,
           MAX(territoriokey)  AS territoriokey,
           MAX(clientekey)     AS clientekey,
           MAX(subtotalpedido) AS subtotalpedido
    FROM hechosventas
    GROUP BY numeropedido
)
SELECT r.nombreterritorio                AS territorio,
       COUNT(*)                          AS pedidos,
       COUNT(DISTINCT p.clientekey)      AS clientes,
       ROUND(SUM(p.subtotalpedido), 2)   AS ventas,
       ROUND(AVG(p.subtotalpedido), 2)   AS ticket_promedio_pedido,
       ROUND(SUM(p.subtotalpedido) / COUNT(DISTINCT p.clientekey), 2) AS venta_promedio_por_cliente
FROM pedidos p
JOIN dimterritorio r ON r.territoriokey = p.territoriokey
GROUP BY r.nombreterritorio
ORDER BY ticket_promedio_pedido DESC;

-- P4b) Por tipo de cliente (Persona / Tienda)
WITH pedidos AS (
    SELECT numeropedido,
           MAX(clientekey)     AS clientekey,
           MAX(subtotalpedido) AS subtotalpedido
    FROM hechosventas
    GROUP BY numeropedido
)
SELECT c.tipocliente,
       COUNT(*)                        AS pedidos,
       COUNT(DISTINCT p.clientekey)    AS clientes,
       ROUND(AVG(p.subtotalpedido), 2) AS ticket_promedio_pedido,
       ROUND(SUM(p.subtotalpedido) / COUNT(DISTINCT p.clientekey), 2) AS venta_promedio_por_cliente
FROM pedidos p
JOIN dimcliente c ON c.clientekey = p.clientekey
GROUP BY c.tipocliente
ORDER BY ticket_promedio_pedido DESC;

-- P4c) Top 10 clientes por ticket promedio
WITH pedidos AS (
    SELECT numeropedido,
           MAX(clientekey)     AS clientekey,
           MAX(subtotalpedido) AS subtotalpedido
    FROM hechosventas
    GROUP BY numeropedido
)
SELECT c.nombrecliente,
       c.tipocliente,
       COUNT(*)                        AS pedidos,
       ROUND(AVG(p.subtotalpedido), 2) AS ticket_promedio_pedido,
       ROUND(SUM(p.subtotalpedido), 2) AS ventas
FROM pedidos p
JOIN dimcliente c ON c.clientekey = p.clientekey
GROUP BY c.clientekey, c.nombrecliente, c.tipocliente
ORDER BY ticket_promedio_pedido DESC
LIMIT 10;


-- =====================================================================
-- P5. Categoria de producto que deja mas margen
-- =====================================================================
SELECT p.categoria,
       ROUND(SUM(h.lineatotal), 2) AS ventas,
       ROUND(SUM(h.margen), 2)     AS margen,
       ROUND(100.0 * SUM(h.margen) / NULLIF(SUM(h.lineatotal), 0), 2) AS margen_pct
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.categoria
ORDER BY margen DESC;


-- =====================================================================
-- P6. Participacion (%) de cada categoria en el total de ventas
-- =====================================================================
SELECT p.categoria,
       ROUND(SUM(h.lineatotal), 2) AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS participacion_pct
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.categoria
ORDER BY participacion_pct DESC;


-- =====================================================================
-- P7. Vendedores que generan mas ingresos
-- =====================================================================

-- P7a) Ranking de vendedores (sin la fila -1)
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       v.nombrevendedor,
       v.cargo,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       ROUND(SUM(h.lineatotal), 2)    AS ventas,
       ROUND(SUM(h.margen), 2)        AS margen
FROM hechosventas h
JOIN dimvendedor v ON v.vendedorkey = h.vendedorkey
WHERE v.vendedorkey <> -1
GROUP BY v.vendedorkey, v.nombrevendedor, v.cargo
ORDER BY ventas DESC;

-- P7b) Contexto: ventas con vendedor frente a ventas en linea (sin vendedor)
SELECT CASE WHEN h.vendedorkey = -1 THEN 'Sin vendedor (en linea)'
            ELSE 'Con vendedor' END   AS canal,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       COUNT(*)                       AS lineas,
       ROUND(SUM(h.lineatotal), 2)    AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS participacion_pct
FROM hechosventas h
GROUP BY 1
ORDER BY ventas DESC;


-- =====================================================================
-- P8. Impacto de los descuentos en las ventas
--     descuentounitario es una fraccion del precio (0.10 = 10 %).
--     Venta bruta    = cantidad * preciounitario
--     Monto descuento = venta bruta - lineatotal
-- =====================================================================

-- P8a) Por nivel de descuento
SELECT ROUND(h.descuentounitario * 100, 0)                         AS descuento_pct,
       COUNT(*)                                                    AS lineas,
       SUM(h.cantidad)                                             AS unidades,
       ROUND(SUM(h.cantidad * h.preciounitario), 2)                AS venta_bruta,
       ROUND(SUM(h.cantidad * h.preciounitario) - SUM(h.lineatotal), 2) AS monto_descuento,
       ROUND(SUM(h.lineatotal), 2)                                 AS venta_neta,
       ROUND(SUM(h.cantidad)::numeric / COUNT(*), 2)               AS unidades_por_linea,
       ROUND(100.0 * SUM(h.margen) / NULLIF(SUM(h.lineatotal), 0), 2) AS margen_pct
FROM hechosventas h
GROUP BY h.descuentounitario
ORDER BY h.descuentounitario;

-- P8b) Resumen: lineas con descuento frente a lineas sin descuento
SELECT CASE WHEN h.descuentounitario > 0 THEN 'Con descuento'
            ELSE 'Sin descuento' END                                AS grupo,
       COUNT(*)                                                    AS lineas,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)          AS lineas_pct,
       ROUND(SUM(h.lineatotal), 2)                                 AS venta_neta,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS ventas_pct,
       ROUND(SUM(h.cantidad * h.preciounitario) - SUM(h.lineatotal), 2) AS monto_descuento,
       ROUND(SUM(h.cantidad)::numeric / COUNT(*), 2)               AS unidades_por_linea,
       ROUND(100.0 * SUM(h.margen) / NULLIF(SUM(h.lineatotal), 0), 2) AS margen_pct
FROM hechosventas h
GROUP BY 1
ORDER BY 1;

-- P8c) Por promocion
SELECT m.descripcionpromocion,
       m.tipopromocion,
       ROUND(m.porcentajedescuento * 100, 0)                       AS descuento_promocion_pct,
       COUNT(*)                                                    AS lineas,
       ROUND(SUM(h.lineatotal), 2)                                 AS venta_neta,
       ROUND(SUM(h.cantidad * h.preciounitario) - SUM(h.lineatotal), 2) AS monto_descuento,
       ROUND(100.0 * SUM(h.margen) / NULLIF(SUM(h.lineatotal), 0), 2) AS margen_pct
FROM hechosventas h
JOIN dimpromocion m ON m.promocionkey = h.promocionkey
GROUP BY m.promocionkey, m.descripcionpromocion, m.tipopromocion, m.porcentajedescuento
ORDER BY venta_neta DESC;
