-- =====================================================================
-- JulianSamantha - Perfilado del origen antes de cargar HechosVentas
-- 07_perfilado_origen_sqlserver.sql
-- Ejecutar en SSMS sobre AdventureWorks2022. Solo lectura.
-- Resultados obtenidos el 19-nov-2026 (anotados en cada consulta).
-- =====================================================================
USE AdventureWorks2022;

-- 1) Cabeceras: valores faltantes y filtro CurrencyRateID del manual
--    Resultado: 31465 | 27659 | 0 | 27659 | 13976
SELECT COUNT(*)                                                    AS pedidos,
       SUM(CASE WHEN SalesPersonID  IS NULL THEN 1 ELSE 0 END)     AS sin_vendedor,
       SUM(CASE WHEN TerritoryID    IS NULL THEN 1 ELSE 0 END)     AS sin_territorio,
       SUM(CASE WHEN OnlineOrderFlag = 1    THEN 1 ELSE 0 END)     AS pedidos_online,
       SUM(CASE WHEN CurrencyRateID IS NOT NULL THEN 1 ELSE 0 END) AS con_tasa_cambio
FROM Sales.SalesOrderHeader;

-- 2) Efecto del filtro CurrencyRateID IS NULL sobre las lineas, por territorio
--    Resultado: el filtro excluiria 46033 lineas (37,9 %)
SELECT t.Name AS territorio,
       SUM(CASE WHEN h.CurrencyRateID IS NULL     THEN 1 ELSE 0 END) AS lineas_sin_tasa,
       SUM(CASE WHEN h.CurrencyRateID IS NOT NULL THEN 1 ELSE 0 END) AS lineas_con_tasa
FROM Sales.SalesOrderDetail d
JOIN Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
JOIN Sales.SalesTerritory   t ON t.TerritoryID  = h.TerritoryID
GROUP BY t.Name
ORDER BY t.Name;

-- 3) Valores del descuento por linea (fraccion del precio)
--    Resultado: 9 valores entre 0.00 y 0.40; 118035 lineas sin descuento
SELECT UnitPriceDiscount, COUNT(*) AS lineas
FROM Sales.SalesOrderDetail
GROUP BY UnitPriceDiscount
ORDER BY UnitPriceDiscount;

-- 4) Totales de control a nivel de linea
--    Resultado: 121317 | 31465 | 274914 | 109846381.399888 | 9371903.626388
SELECT COUNT(*)                                       AS lineas,
       COUNT(DISTINCT d.SalesOrderID)                 AS pedidos,
       SUM(d.OrderQty)                                AS unidades,
       SUM(d.LineTotal)                               AS ventas_linea,
       SUM(d.LineTotal - d.OrderQty * p.StandardCost) AS margen
FROM Sales.SalesOrderDetail d
JOIN Production.Product p ON p.ProductID = d.ProductID;

-- 5) Totales de control a nivel de pedido
--    Resultado: 109846381.4039 | 123216786.1159
SELECT SUM(SubTotal) AS subtotal_pedidos, SUM(TotalDue) AS total_pedidos
FROM Sales.SalesOrderHeader;

-- 6) Lineas sin vendedor
--    Resultado: 60398
SELECT COUNT(*) AS lineas_sin_vendedor
FROM Sales.SalesOrderDetail d
JOIN Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
WHERE h.SalesPersonID IS NULL;

-- 7) Margen con costo actual frente a costo historico (ProductCostHistory)
--    Resultado: Con vendedor -2316039.25 / +470482.58 (64 lineas sin costo historico)
--               En linea     11687942.88 / 12080883.65 (0)
SELECT CASE WHEN h.SalesPersonID IS NULL THEN 'En linea' ELSE 'Con vendedor' END AS canal,
       SUM(d.LineTotal)                                      AS ventas,
       SUM(d.LineTotal - d.OrderQty * p.StandardCost)        AS margen_costo_actual,
       SUM(d.LineTotal - d.OrderQty * ch.StandardCost)       AS margen_costo_historico,
       SUM(CASE WHEN ch.ProductID IS NULL THEN 1 ELSE 0 END) AS lineas_sin_costo_historico
FROM Sales.SalesOrderDetail d
JOIN Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
JOIN Production.Product     p ON p.ProductID    = d.ProductID
LEFT JOIN Production.ProductCostHistory ch
       ON ch.ProductID = d.ProductID
      AND h.OrderDate >= ch.StartDate
      AND (ch.EndDate IS NULL OR h.OrderDate <= ch.EndDate)
GROUP BY CASE WHEN h.SalesPersonID IS NULL THEN 'En linea' ELSE 'Con vendedor' END;
