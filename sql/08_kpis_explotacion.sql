-- =====================================================================
-- JulianSamantha - Explotacion del Data Warehouse (PostgreSQL)
-- 08_kpis_explotacion.sql
-- KPIs 1 a 8 de la guia "Explotacion del Data Warehouse (KPIs + Tablero)".
--
-- Uso: pgAdmin, base juliansamantha. Seleccionar UNA consulta y pulsar F5.
-- Solo lectura: ninguna consulta modifica datos.
--
-- Equivalencia de nombres (la guia permite adaptarlos; grano y medidas
-- se mantienen):
--   FactVentas   -> hechosventas    (grano: una fila por linea de pedido)
--   DimFecha     -> dimtiempo       DimOferta -> dimpromocion
--   SalesOrderID -> numeropedido    CostoEstandar -> costoestandarunitario
--
-- Reglas usadas en todas las consultas:
--   * Ventas = SUM(lineatotal) (sin impuestos ni flete).
--   * Costo  = SUM(cantidad * costoestandarunitario) (costo estandar actual).
--   * Pedidos = COUNT(DISTINCT numeropedido).
--   * Ticket promedio = Ventas / Pedidos (igual que la medida DAX del tablero).
--   * Vendedor -1 = "Sin vendedor" (ventas en linea): se muestra aparte.
--   * Datos del 31-may-2011 al 30-jun-2014: 2011 y 2014 son anios parciales.
-- =====================================================================


-- =====================================================================
-- KPI 1. Como evolucionan las ventas?
-- Decision: identificar meses fuertes y debiles para planear inventario,
-- personal y campanas, y detectar cambios de tendencia a tiempo.
-- =====================================================================

-- KPI 1a) Ventas, unidades y pedidos por anio y mes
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

-- KPI 1b) Resumen anual (indica cuantos meses tiene cada anio)
SELECT t.anio,
       COUNT(DISTINCT t.mes)          AS meses_con_ventas,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       SUM(h.cantidad)                AS unidades,
       ROUND(SUM(h.lineatotal), 2)    AS ventas
FROM hechosventas h
JOIN dimtiempo t ON t.fechakey = h.fechakey
GROUP BY t.anio
ORDER BY t.anio;


-- =====================================================================
-- KPI 2. Cuales son los productos que mas venden?
-- Decision: asegurar stock y priorizar en promociones los productos que
-- generan mas ingresos.
-- =====================================================================
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       p.nombreproducto,
       p.categoria,
       p.subcategoria,
       SUM(h.cantidad)             AS unidades,
       ROUND(SUM(h.lineatotal), 2) AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / (SELECT SUM(lineatotal) FROM hechosventas), 2) AS pct_ventas_total
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.productokey, p.nombreproducto, p.categoria, p.subcategoria
ORDER BY ventas DESC
LIMIT 10;


-- =====================================================================
-- KPI 3. Donde vendo mas?
-- Decision: decidir en que regiones invertir fuerza de ventas y en
-- cuales revisar la estrategia.
-- =====================================================================

-- KPI 3a) Por grupo de territorio
SELECT r.grupoterritorio,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       ROUND(SUM(h.lineatotal), 2)    AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS pct_ventas
FROM hechosventas h
JOIN dimterritorio r ON r.territoriokey = h.territoriokey
GROUP BY r.grupoterritorio
ORDER BY ventas DESC;

-- KPI 3b) Por territorio, de mayor a menor
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       r.nombreterritorio             AS territorio,
       r.nombrepais                   AS pais,
       r.grupoterritorio,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       ROUND(SUM(h.lineatotal), 2)    AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS pct_ventas
FROM hechosventas h
JOIN dimterritorio r ON r.territoriokey = h.territoriokey
GROUP BY r.territoriokey, r.nombreterritorio, r.nombrepais, r.grupoterritorio
ORDER BY ventas DESC;


-- =====================================================================
-- KPI 4. Cuanto gastan mis clientes por pedido?
-- Decision: definir metas de ticket, programas para clientes de alto
-- valor y estrategias de venta cruzada.
-- =====================================================================

-- KPI 4a) Indicadores generales
SELECT COUNT(DISTINCT numeropedido)                                  AS pedidos,
       COUNT(DISTINCT clientekey)                                    AS clientes,
       ROUND(SUM(lineatotal), 2)                                     AS ventas,
       ROUND(SUM(lineatotal) / COUNT(DISTINCT numeropedido), 2)      AS ticket_promedio
FROM hechosventas;

-- KPI 4b) Por tipo de cliente (Tienda / Persona)
SELECT c.tipocliente,
       COUNT(DISTINCT h.numeropedido)                                    AS pedidos,
       COUNT(DISTINCT h.clientekey)                                      AS clientes,
       ROUND(SUM(h.lineatotal), 2)                                       AS ventas,
       ROUND(SUM(h.lineatotal) / COUNT(DISTINCT h.numeropedido), 2)      AS ticket_promedio,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS pct_ventas
FROM hechosventas h
JOIN dimcliente c ON c.clientekey = h.clientekey
GROUP BY c.tipocliente
ORDER BY ventas DESC;

-- KPI 4c) Top 10 clientes por ventas
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       c.nombrecliente,
       c.tipocliente,
       COUNT(DISTINCT h.numeropedido)                               AS pedidos,
       ROUND(SUM(h.lineatotal), 2)                                  AS ventas,
       ROUND(SUM(h.lineatotal) / COUNT(DISTINCT h.numeropedido), 2) AS ticket_promedio
FROM hechosventas h
JOIN dimcliente c ON c.clientekey = h.clientekey
GROUP BY c.clientekey, c.nombrecliente, c.tipocliente
ORDER BY ventas DESC
LIMIT 10;


-- =====================================================================
-- KPI 5. Las ofertas ayudan a vender?
-- Decision: mantener, ajustar o eliminar ofertas segun el volumen y el
-- margen que generan.
-- "Con oferta" = linea con una oferta asignada distinta de "No Discount"
-- (specialofferid <> 1). Ojo: 2.151 lineas tienen oferta asignada pero
-- descuento aplicado 0 (dato de origen); KPI 5b lo muestra.
-- =====================================================================

-- KPI 5a) Con oferta vs. sin oferta
SELECT CASE WHEN m.specialofferid = 1 THEN 'Sin oferta' ELSE 'Con oferta' END AS grupo,
       COUNT(*)                                                          AS lineas,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                AS pct_lineas,
       SUM(h.cantidad)                                                   AS unidades,
       ROUND(SUM(h.cantidad)::numeric / COUNT(*), 2)                     AS unidades_por_linea,
       ROUND(SUM(h.lineatotal), 2)                                       AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS pct_ventas,
       ROUND(100.0 * SUM(h.margen) / NULLIF(SUM(h.lineatotal), 0), 2)    AS margen_pct
FROM hechosventas h
JOIN dimpromocion m ON m.promocionkey = h.promocionkey
GROUP BY 1
ORDER BY 1;

-- KPI 5b) Oferta asignada frente a descuento realmente aplicado
SELECT CASE WHEN m.specialofferid = 1 THEN 'Sin oferta' ELSE 'Con oferta' END AS oferta_asignada,
       CASE WHEN h.descuentounitario > 0 THEN 'Con descuento' ELSE 'Sin descuento' END AS descuento_aplicado,
       COUNT(*)                    AS lineas,
       ROUND(SUM(h.lineatotal), 2) AS ventas
FROM hechosventas h
JOIN dimpromocion m ON m.promocionkey = h.promocionkey
GROUP BY 1, 2
ORDER BY 1, 2;


-- =====================================================================
-- KPI 6. Estoy creciendo anio a anio?
-- Decision: reforzar los territorios que crecen y atender a tiempo los
-- que caen.
-- =====================================================================

-- KPI 6a) Ventas por territorio y anio con crecimiento interanual (LAG)
SELECT territorio,
       anio,
       meses_con_ventas,
       ventas,
       LAG(ventas) OVER w AS ventas_anio_anterior,
       ROUND(100.0 * (ventas - LAG(ventas) OVER w) / NULLIF(LAG(ventas) OVER w, 0), 2) AS yoy_pct
FROM (SELECT r.nombreterritorio          AS territorio,
             t.anio,
             COUNT(DISTINCT t.mes)       AS meses_con_ventas,
             ROUND(SUM(h.lineatotal), 2) AS ventas
      FROM hechosventas h
      JOIN dimterritorio r ON r.territoriokey = h.territoriokey
      JOIN dimtiempo     t ON t.fechakey      = h.fechakey
      GROUP BY r.nombreterritorio, t.anio) x
WINDOW w AS (PARTITION BY territorio ORDER BY anio)
ORDER BY territorio, anio;

-- KPI 6b) Crecimiento comparable: enero-junio de cada anio (LAG sobre el mismo periodo)
SELECT territorio,
       anio,
       ventas_ene_jun,
       LAG(ventas_ene_jun) OVER w AS ventas_ene_jun_anio_anterior,
       ROUND(100.0 * (ventas_ene_jun - LAG(ventas_ene_jun) OVER w)
             / NULLIF(LAG(ventas_ene_jun) OVER w, 0), 2) AS yoy_pct
FROM (SELECT r.nombreterritorio          AS territorio,
             t.anio,
             ROUND(SUM(h.lineatotal), 2) AS ventas_ene_jun
      FROM hechosventas h
      JOIN dimterritorio r ON r.territoriokey = h.territoriokey
      JOIN dimtiempo     t ON t.fechakey      = h.fechakey
      WHERE t.mes BETWEEN 1 AND 6
      GROUP BY r.nombreterritorio, t.anio) x
WINDOW w AS (PARTITION BY territorio ORDER BY anio)
ORDER BY territorio, anio;


-- =====================================================================
-- KPI 7. Desempeno por vendedor
-- Decision: reconocer a los vendedores de mejor desempeno, fijar metas
-- y redistribuir cuentas.
-- =====================================================================

-- KPI 7a) Ranking de vendedores (sin la fila -1)
SELECT RANK() OVER (ORDER BY SUM(h.lineatotal) DESC) AS puesto,
       v.nombrevendedor,
       v.cargo,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       SUM(h.cantidad)                AS unidades,
       ROUND(SUM(h.lineatotal), 2)    AS ventas
FROM hechosventas h
JOIN dimvendedor v ON v.vendedorkey = h.vendedorkey
WHERE v.vendedorkey <> -1
GROUP BY v.vendedorkey, v.nombrevendedor, v.cargo
ORDER BY ventas DESC;

-- KPI 7b) Contexto: ventas con vendedor frente a ventas en linea
SELECT CASE WHEN h.vendedorkey = -1 THEN 'Sin vendedor (en linea)' ELSE 'Con vendedor' END AS canal,
       COUNT(DISTINCT h.numeropedido) AS pedidos,
       SUM(h.cantidad)                AS unidades,
       ROUND(SUM(h.lineatotal), 2)    AS ventas,
       ROUND(100.0 * SUM(h.lineatotal) / SUM(SUM(h.lineatotal)) OVER (), 2) AS pct_ventas
FROM hechosventas h
GROUP BY 1
ORDER BY ventas DESC;


-- =====================================================================
-- KPI 8. Margen por categoria de producto
-- Decision: decidir que categorias impulsar y en cuales revisar precios
-- o costos.
-- =====================================================================
SELECT p.categoria,
       ROUND(SUM(h.lineatotal), 2)                                AS ventas,
       ROUND(SUM(h.cantidad * h.costoestandarunitario), 2)        AS costo,
       ROUND(SUM(h.lineatotal - h.cantidad * h.costoestandarunitario), 2) AS margen,
       ROUND(100.0 * SUM(h.lineatotal - h.cantidad * h.costoestandarunitario)
             / NULLIF(SUM(h.lineatotal), 0), 2)                   AS margen_pct
FROM hechosventas h
JOIN dimproducto p ON p.productokey = h.productokey
GROUP BY p.categoria
ORDER BY margen DESC;
