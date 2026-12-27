/* =====================================================================
   inventario_legacy: migración de MariaDB a Microsoft SQL Server
   Requisitos: SQL Server 2016 SP1 o superior.
   Ejecución:  SSMS (abrir y presionar F5), o bien
               sqlcmd -S servidor -U usuario -I -b -f 65001 -i 01_inventario_legacy_sqlserver.sql
   ATENCIÓN:   si ya existe una base llamada inventario_legacy, la elimina
               y la vuelve a crear.
   ===================================================================== */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE master;
GO
IF DB_ID(N'inventario_legacy') IS NOT NULL
BEGIN
    ALTER DATABASE inventario_legacy SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE inventario_legacy;
END;
GO
-- utf8mb4_unicode_ci no distingue mayúsculas ni tildes: equivale a CI_AI.
CREATE DATABASE inventario_legacy COLLATE Latin1_General_100_CI_AI_SC;
GO
USE inventario_legacy;
GO

/* ---------- 1. Tablas ---------- */
CREATE TABLE dbo.categorias (
    id_categoria INT IDENTITY(1,1) NOT NULL,
    nombre       NVARCHAR(100)     NOT NULL,
    descripcion  NVARCHAR(MAX)     NULL,
    CONSTRAINT pk_categorias PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categorias_nombre UNIQUE (nombre)
);

CREATE TABLE dbo.proveedores (
    id_proveedor INT IDENTITY(1,1) NOT NULL,
    nombre       NVARCHAR(150)     NOT NULL,
    telefono     NVARCHAR(20)      NULL,
    correo       NVARCHAR(100)     NULL,
    CONSTRAINT pk_proveedores PRIMARY KEY (id_proveedor)
);

CREATE TABLE dbo.clientes (
    id_cliente INT IDENTITY(1,1) NOT NULL,
    nombre     NVARCHAR(150)     NOT NULL,
    cedula     NVARCHAR(10)      NULL,
    correo     NVARCHAR(100)     NULL,
    activo     BIT               NOT NULL CONSTRAINT df_clientes_activo DEFAULT (1),
    CONSTRAINT pk_clientes PRIMARY KEY (id_cliente)
);

CREATE TABLE dbo.productos (
    id_producto    INT IDENTITY(1,1) NOT NULL,
    id_categoria   INT               NOT NULL,
    id_proveedor   INT               NOT NULL,
    nombre         NVARCHAR(150)     NOT NULL,
    precio         DECIMAL(10,2)     NOT NULL,
    stock          INT               NOT NULL CONSTRAINT df_productos_stock  DEFAULT (0),
    estado         VARCHAR(8)        NOT NULL CONSTRAINT df_productos_estado DEFAULT ('ACTIVO'),
    fecha_registro DATETIME2(0)      NULL     CONSTRAINT df_productos_fecha  DEFAULT (SYSDATETIME()),
    CONSTRAINT pk_productos PRIMARY KEY (id_producto),
    CONSTRAINT fk_productos_categorias  FOREIGN KEY (id_categoria) REFERENCES dbo.categorias (id_categoria),
    CONSTRAINT fk_productos_proveedores FOREIGN KEY (id_proveedor) REFERENCES dbo.proveedores (id_proveedor),
    CONSTRAINT ck_productos_precio CHECK (precio >= 0),
    CONSTRAINT ck_productos_stock  CHECK (stock >= 0),
    CONSTRAINT ck_productos_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

CREATE TABLE dbo.ventas (
    id_venta   INT IDENTITY(1,1) NOT NULL,
    id_cliente INT               NOT NULL,
    fecha      DATETIME2(0)      NULL     CONSTRAINT df_ventas_fecha DEFAULT (SYSDATETIME()),
    total      DECIMAL(12,2)     NOT NULL CONSTRAINT df_ventas_total DEFAULT (0),
    CONSTRAINT pk_ventas PRIMARY KEY (id_venta),
    CONSTRAINT fk_ventas_clientes FOREIGN KEY (id_cliente) REFERENCES dbo.clientes (id_cliente)
);

CREATE TABLE dbo.detalle_venta (
    id_detalle      INT IDENTITY(1,1) NOT NULL,
    id_venta        INT               NOT NULL,
    id_producto     INT               NOT NULL,
    cantidad        INT               NOT NULL,
    precio_unitario DECIMAL(10,2)     NOT NULL,
    subtotal        AS CAST(cantidad * precio_unitario AS DECIMAL(12,2)) PERSISTED,
    CONSTRAINT pk_detalle_venta PRIMARY KEY (id_detalle),
    CONSTRAINT fk_detalle_ventas    FOREIGN KEY (id_venta)    REFERENCES dbo.ventas (id_venta),
    CONSTRAINT fk_detalle_productos FOREIGN KEY (id_producto) REFERENCES dbo.productos (id_producto),
    CONSTRAINT ck_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalle_precio   CHECK (precio_unitario >= 0)
);
GO

/* ---------- 2. Índices ---------- */
-- MariaDB admite varios NULL en una columna UNIQUE; SQL Server solo uno.
-- El índice filtrado conserva el comportamiento original.
CREATE UNIQUE INDEX uq_clientes_cedula ON dbo.clientes (cedula) WHERE cedula IS NOT NULL;
CREATE INDEX idx_producto_nombre ON dbo.productos (nombre);
CREATE INDEX idx_venta_fecha     ON dbo.ventas (fecha);
-- InnoDB indexa las claves foráneas automáticamente; SQL Server no.
CREATE INDEX idx_productos_categoria ON dbo.productos (id_categoria);
CREATE INDEX idx_productos_proveedor ON dbo.productos (id_proveedor);
CREATE INDEX idx_ventas_cliente      ON dbo.ventas (id_cliente);
CREATE INDEX idx_detalle_venta       ON dbo.detalle_venta (id_venta);
CREATE INDEX idx_detalle_producto    ON dbo.detalle_venta (id_producto);
GO

/* ---------- 3. Datos (75 registros, con sus identificadores originales) ---------- */
SET IDENTITY_INSERT dbo.categorias ON;
INSERT INTO dbo.categorias (id_categoria, nombre, descripcion) VALUES
(1, N'Computación', N'Equipos'),
(2, N'Periféricos', N'Accesorios'),
(3, N'Redes', N'Conectividad'),
(4, N'Almacenamiento', N'Discos'),
(5, N'Oficina', N'Suministros');
SET IDENTITY_INSERT dbo.categorias OFF;
GO

SET IDENTITY_INSERT dbo.proveedores ON;
INSERT INTO dbo.proveedores (id_proveedor, nombre, telefono, correo) VALUES
(1, N'Proveedor Andino', N'0990000001', N'p1@example.com'),
(2, N'Tecnología Costa', N'0990000002', N'p2@example.com'),
(3, N'Red Digital', N'0990000003', N'p3@example.com'),
(4, N'Discos Ecuador', N'0990000004', N'p4@example.com'),
(5, N'Oficina Central', N'0990000005', NULL);
SET IDENTITY_INSERT dbo.proveedores OFF;
GO

SET IDENTITY_INSERT dbo.clientes ON;
INSERT INTO dbo.clientes (id_cliente, nombre, cedula, correo, activo) VALUES
(1, N'Cliente 01', N'0000000001', N'cliente1@example.com', 1),
(2, N'Cliente 02', N'0000000002', N'cliente2@example.com', 1),
(3, N'Cliente 03', N'0000000003', N'cliente3@example.com', 1),
(4, N'Cliente 04', N'0000000004', N'cliente4@example.com', 1),
(5, N'Cliente 05', N'0000000005', N'cliente5@example.com', 1),
(6, N'Cliente 06', N'0000000006', N'cliente6@example.com', 1),
(7, N'Cliente 07', N'0000000007', N'cliente7@example.com', 1),
(8, N'Cliente 08', N'0000000008', N'cliente8@example.com', 1),
(9, N'Cliente 09', N'0000000009', N'cliente9@example.com', 1),
(10, N'Cliente 10', N'0000000010', N'cliente10@example.com', 0);
SET IDENTITY_INSERT dbo.clientes OFF;
GO

SET IDENTITY_INSERT dbo.productos ON;
INSERT INTO dbo.productos (id_producto, id_categoria, id_proveedor, nombre, precio, stock, estado) VALUES
(1, 1, 1, N'Laptop', 650, 30, N'ACTIVO'),
(2, 1, 1, N'Monitor', 150, 31, N'ACTIVO'),
(3, 1, 1, N'Mini PC', 350, 32, N'ACTIVO'),
(4, 1, 1, N'Tablet', 220, 33, N'ACTIVO'),
(5, 2, 2, N'Teclado', 25, 34, N'ACTIVO'),
(6, 2, 2, N'Ratón', 15, 35, N'ACTIVO'),
(7, 2, 2, N'Cámara web', 40, 36, N'ACTIVO'),
(8, 2, 2, N'Audífonos', 35, 37, N'ACTIVO'),
(9, 3, 3, N'Router', 60, 38, N'ACTIVO'),
(10, 3, 3, N'Switch', 45, 39, N'ACTIVO'),
(11, 3, 3, N'Cable de red', 5, 40, N'ACTIVO'),
(12, 3, 3, N'Adaptador WiFi', 20, 41, N'ACTIVO'),
(13, 4, 4, N'SSD 500 GB', 55, 42, N'ACTIVO'),
(14, 4, 4, N'SSD 1 TB', 90, 43, N'ACTIVO'),
(15, 4, 4, N'Disco externo', 75, 44, N'ACTIVO'),
(16, 4, 4, N'Memoria USB', 12, 45, N'ACTIVO'),
(17, 5, 5, N'Papel A4', 6, 46, N'ACTIVO'),
(18, 5, 5, N'Grapadora', 8, 47, N'ACTIVO'),
(19, 5, 5, N'Calculadora', 18, 48, N'ACTIVO'),
(20, 5, 5, N'Carpeta', 3, 49, N'INACTIVO');
SET IDENTITY_INSERT dbo.productos OFF;
GO

SET IDENTITY_INSERT dbo.ventas ON;
INSERT INTO dbo.ventas (id_venta, id_cliente, fecha) VALUES
(1, 1, '2026-12-01T10:00:00'),
(2, 2, '2026-12-02T10:00:00'),
(3, 3, '2026-12-03T10:00:00'),
(4, 4, '2026-12-04T10:00:00'),
(5, 5, '2026-12-05T10:00:00'),
(6, 6, '2026-12-06T10:00:00'),
(7, 7, '2026-12-07T10:00:00'),
(8, 8, '2026-12-08T10:00:00'),
(9, 9, '2026-12-09T10:00:00'),
(10, 10, '2026-12-10T10:00:00');
SET IDENTITY_INSERT dbo.ventas OFF;
GO

SET IDENTITY_INSERT dbo.detalle_venta ON;
INSERT INTO dbo.detalle_venta (id_detalle, id_venta, id_producto, cantidad, precio_unitario) VALUES
(1, 1, 1, 1, 650),
(2, 2, 2, 2, 150),
(3, 3, 3, 3, 350),
(4, 4, 4, 1, 220),
(5, 5, 5, 2, 25),
(6, 6, 6, 3, 15),
(7, 7, 7, 1, 40),
(8, 8, 8, 2, 35),
(9, 9, 9, 3, 60),
(10, 10, 10, 1, 45),
(11, 1, 11, 2, 5),
(12, 2, 12, 3, 20),
(13, 3, 13, 1, 55),
(14, 4, 14, 2, 90),
(15, 5, 15, 3, 75),
(16, 6, 16, 1, 12),
(17, 7, 17, 2, 6),
(18, 8, 18, 3, 8),
(19, 9, 19, 1, 18),
(20, 10, 20, 2, 3),
(21, 1, 1, 3, 650),
(22, 2, 2, 1, 150),
(23, 3, 3, 2, 350),
(24, 4, 4, 3, 220),
(25, 5, 5, 1, 25);
SET IDENTITY_INSERT dbo.detalle_venta OFF;
GO

-- Total de cada venta, igual que en el script original.
UPDATE v
SET total = (SELECT COALESCE(SUM(d.subtotal), 0) FROM dbo.detalle_venta AS d WHERE d.id_venta = v.id_venta)
FROM dbo.ventas AS v;
GO

/* ---------- 4. Vista ---------- */
CREATE VIEW dbo.vista_inventario
AS
SELECT p.id_producto, p.nombre, c.nombre AS categoria, p.stock, p.precio, p.stock * p.precio AS valor
FROM dbo.productos AS p
JOIN dbo.categorias AS c ON p.id_categoria = c.id_categoria;
GO

/* ---------- 5. Procedimiento almacenado ---------- */
CREATE PROCEDURE dbo.consultar_ventas_cliente
    @p_cliente INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT id_venta, id_cliente, fecha, total
    FROM dbo.ventas
    WHERE id_cliente = @p_cliente
    ORDER BY fecha;
END;
GO

/* ---------- 6. Triggers ----------
   En SQL Server el trigger se dispara una vez por sentencia, no por fila.
   Por eso se agrupan las filas de inserted y deleted. */
CREATE TRIGGER dbo.trg_detalle_insert ON dbo.detalle_venta AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE v
    SET total = v.total + i.suma
    FROM dbo.ventas AS v
    JOIN (SELECT id_venta, SUM(subtotal) AS suma FROM inserted GROUP BY id_venta) AS i
      ON i.id_venta = v.id_venta;
END;
GO
CREATE TRIGGER dbo.trg_detalle_delete ON dbo.detalle_venta AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE v
    SET total = v.total - d.suma
    FROM dbo.ventas AS v
    JOIN (SELECT id_venta, SUM(subtotal) AS suma FROM deleted GROUP BY id_venta) AS d
      ON d.id_venta = v.id_venta;
END;
GO
CREATE TRIGGER dbo.trg_detalle_update ON dbo.detalle_venta AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE v
    SET total = v.total + x.diferencia
    FROM dbo.ventas AS v
    JOIN (SELECT m.id_venta, SUM(m.monto) AS diferencia
          FROM (SELECT id_venta, subtotal AS monto FROM inserted
                UNION ALL
                SELECT id_venta, -subtotal FROM deleted) AS m
          GROUP BY m.id_venta) AS x
      ON x.id_venta = v.id_venta;
END;
GO

/* ---------- 7. Verificación ---------- */
SELECT 'categorias' AS tabla, COUNT(*) AS registros FROM dbo.categorias
UNION ALL SELECT 'proveedores',   COUNT(*) FROM dbo.proveedores
UNION ALL SELECT 'clientes',      COUNT(*) FROM dbo.clientes
UNION ALL SELECT 'productos',     COUNT(*) FROM dbo.productos
UNION ALL SELECT 'ventas',        COUNT(*) FROM dbo.ventas
UNION ALL SELECT 'detalle_venta', COUNT(*) FROM dbo.detalle_venta;
SELECT SUM(total) AS total_ventas FROM dbo.ventas;
SELECT SUM(stock * precio) AS valor_inventario FROM dbo.productos;
GO
