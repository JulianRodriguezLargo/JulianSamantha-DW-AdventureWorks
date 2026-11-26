-- =====================================================================
-- JulianSamantha - Validacion contra la OLTP (SQL Server)
-- 10_validacion_oltp_sqlserver.sql
-- Ejecutar en SSMS sobre AdventureWorks2022. Solo lectura.
--
-- La guia propone comparar con el filtro CurrencyRateID IS NULL. Nuestro
-- ETL NO aplica ese filtro (decision documentada en el acta v2, seccion 08:
-- eliminaba el 37,9 % de las lineas). Por eso se muestran las dos
-- versiones: "sin filtro" debe cuadrar con el DW; "con filtro" explica la
-- diferencia frente a la guia.
-- =====================================================================
USE AdventureWorks2022;

-- O1) Conteo, pedidos, ventas y margen: sin filtro (criterio del ETL) y con filtro (guia)
SELECT 'Sin filtro (criterio del ETL)'       AS criterio,
       COUNT(*)                              AS lineas,
       COUNT(DISTINCT h.SalesOrderID)        AS pedidos,
       SUM(d.LineTotal)                      AS ventas,
       SUM(d.LineTotal - d.OrderQty * p.StandardCost) AS margen
FROM Sales.SalesOrderDetail d
JOIN Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
JOIN Production.Product     p ON p.ProductID    = d.ProductID
UNION ALL
SELECT 'Con CurrencyRateID IS NULL (guia)',
       COUNT(*),
       COUNT(DISTINCT h.SalesOrderID),
       SUM(d.LineTotal),
       SUM(d.LineTotal - d.OrderQty * p.StandardCost)
FROM Sales.SalesOrderDetail d
JOIN Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
JOIN Production.Product     p ON p.ProductID    = d.ProductID
WHERE h.CurrencyRateID IS NULL;
