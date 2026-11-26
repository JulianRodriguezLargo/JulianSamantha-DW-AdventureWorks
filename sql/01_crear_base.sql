-- =====================================================================
-- 01_crear_base.sql
-- Motor:        PostgreSQL 18
-- Herramienta:  pgAdmin 4 (Query Tool) o psql
-- Conectado a:  base "postgres" (la base JulianSamantha aún no existe)
-- Propósito:    crear la base de datos de la bodega (se ejecuta UNA vez)
-- Sustituir:    nada
--
-- Equivale a las líneas 1-4 del script original de SQL Server:
--   CREATE DATABASE JulianSamantha; GO; USE JulianSamantha; GO
-- PostgreSQL no tiene USE ni GO: después de crear la base hay que
-- abrir una conexión NUEVA hacia ella para ejecutar 02_crear_tablas.sql.
--
-- Convención de nombres: se escriben sin comillas, igual que en el
-- script original. PostgreSQL los guarda en minúsculas
-- (JulianSamantha -> juliansamantha, DimProducto -> dimproducto) y
-- cualquier consulta sin comillas los encuentra, se escriba como se
-- escriba. Regla del proyecto: NUNCA usar comillas dobles en nombres.
-- =====================================================================

CREATE DATABASE JulianSamantha
    WITH ENCODING = 'UTF8'
         TEMPLATE = template0;
