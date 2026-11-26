CREATE DATABASE JulianSamantha;
GO
USE JulianSamantha;
GO


-- DIMENSIONES 
CREATE TABLE DimTiempo (
    FechaKey        INT             NOT NULL PRIMARY KEY,
    Fecha           DATE            NOT NULL,
    Anio            SMALLINT        NOT NULL,
    Trimestre       TINYINT         NOT NULL,
    Mes             TINYINT         NOT NULL,
    NombreMes       NVARCHAR(15)    NOT NULL,
    DiaMes          TINYINT         NOT NULL
);
GO

CREATE TABLE DimProducto (
    ProductoKey     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,  -- Clave sustituta
    ProductID       INT             NOT NULL,                -- Clave del OLTP
    NumeroProducto  NVARCHAR(25)    NOT NULL,
    NombreProducto  NVARCHAR(50)    NOT NULL,
    Subcategoria    NVARCHAR(50)    NOT NULL,
    Categoria       NVARCHAR(50)    NOT NULL
);
GO

CREATE TABLE DimCliente (
    ClienteKey      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,  -- Clave sustituta
    CustomerID      INT             NOT NULL,                -- Clave del OLTP
    NumeroCuenta    VARCHAR(10)     NOT NULL,
    NombreCliente   NVARCHAR(160)   NOT NULL,                -- Persona o tienda
    TipoCliente     NVARCHAR(10)    NOT NULL                 -- 'Persona' o 'Tienda'
);
GO

CREATE TABLE DimTerritorio (
    TerritorioKey    INT IDENTITY(1,1) NOT NULL PRIMARY KEY, -- Clave sustituta
    TerritoryID      INT             NOT NULL,               -- Clave del OLTP
    NombreTerritorio NVARCHAR(50)    NOT NULL,
    GrupoTerritorio  NVARCHAR(50)    NOT NULL,
    CodigoPais       NVARCHAR(3)     NOT NULL,
    NombrePais       NVARCHAR(50)    NOT NULL
);
GO

CREATE TABLE DimVendedor (
    VendedorKey     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,  -- Clave sustituta
    SalesPersonID   INT             NOT NULL,                -- Clave del OLTP
    NombreVendedor  NVARCHAR(160)   NOT NULL,
    Cargo           NVARCHAR(50)    NOT NULL
);
GO

CREATE TABLE DimPromocion (
    PromocionKey         INT IDENTITY(1,1) NOT NULL PRIMARY KEY, -- Clave sustituta
    SpecialOfferID       INT             NOT NULL,               -- Clave del OLTP
    DescripcionPromocion NVARCHAR(255)   NOT NULL,
    TipoPromocion        NVARCHAR(50)    NOT NULL,
    CategoriaPromocion   NVARCHAR(50)    NOT NULL,
    PorcentajeDescuento  SMALLMONEY      NOT NULL
);
GO

CREATE TABLE HechosVentas (
    VentaKey              BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

    -- Claves foráneas hacia las dimensiones
    FechaKey              INT             NOT NULL,
    ProductoKey           INT             NOT NULL,
    ClienteKey            INT             NOT NULL,
    TerritorioKey         INT             NOT NULL,
    VendedorKey           INT             NOT NULL,
    PromocionKey          INT             NOT NULL,

    -- Identificadores del pedido de origen (dimensiones degeneradas)
    NumeroPedido          INT             NOT NULL,   -- SalesOrderID
    NumeroLineaPedido     INT             NOT NULL,   -- SalesOrderDetailID

    -- Medidas a nivel de línea
    Cantidad              SMALLINT        NOT NULL,   -- OrderQty
    PrecioUnitario        MONEY           NOT NULL,   -- UnitPrice
    DescuentoUnitario     MONEY           NOT NULL,   -- UnitPriceDiscount
    LineaTotal            DECIMAL(38,6)   NOT NULL,   -- LineTotal
    CostoEstandarUnitario MONEY           NOT NULL,   -- Product.StandardCost
    Margen                DECIMAL(38,6)   NOT NULL,   -- LineaTotal - Cantidad * CostoEstandarUnitario

    -- Medidas a nivel de cabecera
    SubTotalPedido        MONEY           NOT NULL,   -- SalesOrderHeader.SubTotal
    TotalPedido           MONEY           NOT NULL,   -- SalesOrderHeader.TotalDue

    -- Relaciones con las dimensiones
    FOREIGN KEY (FechaKey)      REFERENCES DimTiempo (FechaKey),
    FOREIGN KEY (ProductoKey)   REFERENCES DimProducto (ProductoKey),
    FOREIGN KEY (ClienteKey)    REFERENCES DimCliente (ClienteKey),
    FOREIGN KEY (TerritorioKey) REFERENCES DimTerritorio (TerritorioKey),
    FOREIGN KEY (VendedorKey)   REFERENCES DimVendedor (VendedorKey),
    FOREIGN KEY (PromocionKey)  REFERENCES DimPromocion (PromocionKey)
);
GO


-- ÍNDICES

CREATE NONCLUSTERED INDEX IX_HechosVentas_Fecha      ON HechosVentas (FechaKey);
CREATE NONCLUSTERED INDEX IX_HechosVentas_Producto   ON HechosVentas (ProductoKey);
CREATE NONCLUSTERED INDEX IX_HechosVentas_Cliente    ON HechosVentas (ClienteKey);
CREATE NONCLUSTERED INDEX IX_HechosVentas_Territorio ON HechosVentas (TerritorioKey);
CREATE NONCLUSTERED INDEX IX_HechosVentas_Vendedor   ON HechosVentas (VendedorKey);
CREATE NONCLUSTERED INDEX IX_HechosVentas_Promocion  ON HechosVentas (PromocionKey);
GO
