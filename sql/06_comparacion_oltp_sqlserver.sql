-- =====================================================================
-- JulianSamantha - Comparacion OLTP frente a la bodega
-- 06_comparacion_oltp_sqlserver.sql
-- Ejecutar en SSMS sobre AdventureWorks2022 (solo lectura).
--
-- Responde la pregunta P5 (categoria con mas margen) directamente sobre
-- el OLTP. Comparar con P5 de 05_kpis_hechosventas.sql en PostgreSQL:
--   * OLTP: 3 JOIN (Product, ProductSubcategory, ProductCategory) y el
--     margen se recalcula en cada consulta.
--   * Bodega: 1 JOIN (dimproducto, ya aplanada) y el margen ya esta
--     calculado en el hecho.
-- Los totales por categoria deben coincidir en ambos motores.
-- =====================================================================
USE AdventureWorks2022;

SELECT ISNULL(pc.Name, N'Sin categoria')                      AS Categoria,
       ROUND(SUM(d.LineTotal), 2)                             AS Ventas,
       ROUND(SUM(d.LineTotal - d.OrderQty * p.StandardCost), 2) AS Margen,
       ROUND(100.0 * SUM(d.LineTotal - d.OrderQty * p.StandardCost)
             / NULLIF(SUM(d.LineTotal), 0), 2)                AS MargenPct
FROM Sales.SalesOrderDetail d
JOIN Production.Product                 p  ON p.ProductID             = d.ProductID
LEFT JOIN Production.ProductSubcategory ps ON ps.ProductSubcategoryID = p.ProductSubcategoryID
LEFT JOIN Production.ProductCategory    pc ON pc.ProductCategoryID    = ps.ProductCategoryID
GROUP BY ISNULL(pc.Name, N'Sin categoria')
ORDER BY Margen DESC;
