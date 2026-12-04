# Bodega de datos de ventas AdventureWorks: ETL con SSIS, PostgreSQL y Power BI

Proyecto de la asignatura **Inteligencia de Negocios** (Ingeniería de Sistemas, UTAP). Toma las ventas de la base transaccional **AdventureWorks2022** (SQL Server), las carga con **SQL Server Integration Services** en un **modelo estrella** en **PostgreSQL** y las explota con consultas KPI en SQL y un tablero en **Power BI Desktop**.

![Tablero en Power BI](docs/img/tablero.png)

## Resultados en una línea

121.317 líneas de venta cargadas sin duplicados y sin borrar tablas, que cuadran al centavo con la fuente (109.846.381,40 USD en ventas y 9.371.903,63 de margen), 8 KPIs de negocio y un tablero de una página.

## Arquitectura

```mermaid
flowchart LR
    A[("AdventureWorks2022<br/>SQL Server 2022<br/>OLTP")] -->|OLE DB| B["SSIS<br/>7 paquetes<br/>Lookup + caché"]
    B -->|ADO.NET / psqlODBC| C[("juliansamantha<br/>PostgreSQL 18<br/>modelo estrella")]
    C --> D["Consultas KPI<br/>SQL"]
    C -->|Importación| E["Tablero<br/>Power BI Desktop"]
    A -.->|validación| C
```

## Modelo estrella

Grano de la tabla de hechos: **una fila por línea de pedido** (`Sales.SalesOrderDetail`).

```mermaid
erDiagram
    DimTiempo     ||--o{ HechosVentas : fechakey
    DimProducto   ||--o{ HechosVentas : productokey
    DimCliente    ||--o{ HechosVentas : clientekey
    DimTerritorio ||--o{ HechosVentas : territoriokey
    DimVendedor   ||--o{ HechosVentas : vendedorkey
    DimPromocion  ||--o{ HechosVentas : promocionkey
    HechosVentas {
        bigint ventakey PK
        int numeropedido
        int numerolineapedido
        smallint cantidad
        numeric preciounitario
        numeric descuentounitario
        numeric lineatotal
        numeric costoestandarunitario
        numeric margen
        numeric subtotalpedido "semi-aditiva"
        numeric totalpedido "semi-aditiva"
    }
```

| Tabla | Filas | Origen |
|---|---|---|
| DimTiempo | 1.461 | Calendario 2011–2014 (clave AAAAMMDD) |
| DimProducto | 504 | Product + ProductSubcategory + ProductCategory |
| DimCliente | 19.820 | Customer + Store + Person (Tienda / Persona) |
| DimTerritorio | 10 | SalesTerritory + CountryRegion |
| DimVendedor | 18 | SalesPerson + Employee + Person, más la fila −1 "Sin vendedor" |
| DimPromocion | 16 | SpecialOffer |
| HechosVentas | 121.317 | SalesOrderDetail + SalesOrderHeader + Product |

## Cómo funciona la carga

Cada paquete SSIS tiene dos tareas de flujo de datos:

1. **Caché:** lee de PostgreSQL las claves de negocio ya cargadas y las guarda en un Cache Connection Manager.
2. **Carga:** lee AdventureWorks, limpia con una columna derivada y pasa por un **Lookup** contra la caché. Solo las filas que no existen (salida *No Match*) llegan al destino.

Por eso los paquetes se pueden ejecutar las veces que sea: la segunda ejecución inserta 0 filas. Ningún paquete usa `DROP`, `TRUNCATE` ni `DELETE`. En `HechosVentas`, seis Lookups más traen las claves sustitutas de las dimensiones y están en *Fail component*: una venta sin dimensión detiene la carga en lugar de perderse.

## Estructura del repositorio

```
├── sql/
│   ├── 00_modelo_original_tsql.sql        Diseño original del modelo (T-SQL, taller 1)
│   ├── 01_crear_base.sql                  PostgreSQL: crea la base juliansamantha
│   ├── 02_crear_tablas.sql                PostgreSQL: tablas, claves, UNIQUE e índices
│   ├── 03_verificar_esquema.sql           PostgreSQL: verificación del esquema
│   ├── 04_validaciones_hechosventas.sql   PostgreSQL: validación de la carga de hechos
│   ├── 05_kpis_hechosventas.sql           PostgreSQL: preguntas de negocio del taller 1
│   ├── 06_comparacion_oltp_sqlserver.sql  SQL Server: misma consulta sobre el OLTP
│   ├── 07_perfilado_origen_sqlserver.sql  SQL Server: perfilado del origen
│   ├── 08_kpis_explotacion.sql            PostgreSQL: los 8 KPIs comentados
│   ├── 09_validacion_dw.sql               PostgreSQL: conteos, sumas y claves huérfanas
│   ├── 10_validacion_oltp_sqlserver.sql   SQL Server: validación con y sin filtro
│   └── 11_usuario_lectura.sql             PostgreSQL: usuario de solo lectura (opcional)
├── ssis/                                  Solución de Visual Studio (7 paquetes .dtsx)
├── powerbi/JulianSamantha_Tablero.pbix    Tablero de Power BI Desktop
└── docs/                                  Acta de entrega del ETL e informe de explotación (PDF)
```

## Requisitos

- SQL Server 2022 con [AdventureWorks2022](https://learn.microsoft.com/sql/samples/adventureworks-install-configure) (versión OLTP) restaurada.
- PostgreSQL 18 y pgAdmin 4.
- psqlODBC (controlador *PostgreSQL Unicode*, x64 y x86).
- Visual Studio 2022 con la extensión *SQL Server Integration Services Projects 2022+*.
- Power BI Desktop.

## Cómo reproducirlo

1. **Bodega.** En pgAdmin, conectado a la base `postgres`, ejecuta `sql/01_crear_base.sql`. Luego abre un Query Tool **sobre `juliansamantha`** y ejecuta `02_crear_tablas.sql` y `03_verificar_esquema.sql`.
2. **ETL.** Abre `ssis/JulianSamantha_ETL.sln`. El proyecto se publica con `ProtectionLevel = DontSaveSensitive`, así que no trae ninguna contraseña: escribe la de tu PostgreSQL local en la conexión `CM_DW_ADONET`. Ajusta el servidor de `CM_AW_OLEDB` si no es `localhost`.
3. Ejecuta los paquetes en este orden: `DimProducto`, `DimTerritorio`, `DimPromocion`, `DimVendedor`, `DimCliente`, `DimTiempo` y por último `HechosVentas`.
4. **Validación.** Ejecuta `sql/09_validacion_dw.sql` en PostgreSQL y `sql/10_validacion_oltp_sqlserver.sql` en SQL Server. Valores esperados: 121.317 líneas, 31.465 pedidos, 109.846.381,40 en ventas y 0 claves huérfanas.
5. **KPIs.** Ejecuta las consultas de `sql/08_kpis_explotacion.sql` una por una.
6. **Tablero.** Abre `powerbi/JulianSamantha_Tablero.pbix`. Trae los datos importados, así que se ve sin conexión. Para actualizarlo contra tu bodega: *Transformar datos → Configuración de origen de datos*, y luego *Actualizar*.

## KPIs y hallazgos

| KPI | Resultado |
|---|---|
| Evolución de ventas | +30,1 % en 2013 frente a 2012; +7,4 % en enero–junio 2014 frente a 2013 |
| Productos que más venden | El top 10 son bicicletas Mountain-200 y Road: 28,2 % de las ventas |
| Dónde se vende más | Norteamérica 72,2 %, Europa 18,1 %, Pacífico 9,7 % |
| Ticket promedio | 3.491 por pedido; tienda 21.148 frente a persona 1.061 |
| Efecto de las ofertas | Triplican las unidades por línea, pero su margen es −14 % |
| Crecimiento interanual | Australia, Alemania y Reino Unido crecen; Northeast y Southeast caen |
| Vendedores | Linda Mitchell, Jillian Carson y Michael Blythe superan los 9 M cada uno |
| Margen por categoría | Bikes deja el 85 % del margen; Accessories tiene el mayor margen porcentual (50 %) |

## Validación contra la fuente

| Métrica | DW (PostgreSQL) | OLTP sin filtro | OLTP con `CurrencyRateID IS NULL` |
|---|---|---|---|
| Líneas | 121.317 | 121.317 | 75.284 |
| Pedidos | 31.465 | 31.465 | 17.489 |
| Ventas | 109.846.381,40 | 109.846.381,40 | 72.418.506,32 |
| Margen | 9.371.903,63 | 9.371.903,63 | 4.339.658,32 |

La bodega no aplica el filtro `CurrencyRateID IS NULL` del manual de referencia, porque elimina el 37,9 % de las líneas, casi todas de Reino Unido, Australia y Canadá. Los importes de AdventureWorks están en USD para todos los pedidos: las tasas de `Sales.CurrencyRate` convierten siempre desde USD.

## Decisiones y limitaciones

- Las claves sustitutas las genera PostgreSQL (`GENERATED BY DEFAULT AS IDENTITY`). Las claves de negocio y el grano de hechos tienen restricción `UNIQUE`.
- Las ventas en línea no tienen vendedor: van a la fila especial −1 "Sin vendedor".
- `SubTotalPedido` y `TotalPedido` son semi-aditivas: en las consultas se toma un valor por pedido antes de sumar.
- El margen usa el costo estándar **actual** del producto. Con el costo histórico (`ProductCostHistory`) el margen total sería 11,4 % en lugar de 8,5 %.
- La carga inserta registros nuevos, pero no actualiza cambios del origen (sin dimensiones lentas).
- 2011 y 2014 son años incompletos (31-may-2011 a 30-jun-2014).

## Autores

- Julián Andrés Rodríguez Largo
- Samantha Elena De Aguas Sabalza

Profesor: Rubén Darío Jaramillo Contreras · Inteligencia de Negocios · UTAP, 2026.

Los datos de AdventureWorks son una base de ejemplo de Microsoft.
