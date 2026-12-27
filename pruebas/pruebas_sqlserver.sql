/* Pruebas de funcionamiento en SQL Server.
   Todo se ejecuta en transacciones que se revierten: los datos no cambian. */
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
USE inventario_legacy;
GO
PRINT '== 1. Vista (primeras 5 filas) ==';
SELECT TOP (5) * FROM dbo.vista_inventario ORDER BY id_producto;
PRINT '== 2. Procedimiento: ventas del cliente 1 ==';
EXEC dbo.consultar_ventas_cliente @p_cliente = 1;
GO
PRINT '== 3. Triggers y columna calculada (ventas 1 y 2) ==';
BEGIN TRANSACTION;
DECLARE @r TABLE (paso VARCHAR(40), venta_1 DECIMAL(12,2), venta_2 DECIMAL(12,2));
INSERT @r SELECT '0 inicial', (SELECT total FROM ventas WHERE id_venta=1), (SELECT total FROM ventas WHERE id_venta=2);
INSERT INTO detalle_venta (id_venta,id_producto,cantidad,precio_unitario) VALUES (1,5,2,25),(1,6,1,15),(2,5,1,25);
INSERT @r SELECT '1 insertar 3 filas (+65, +25)', (SELECT total FROM ventas WHERE id_venta=1), (SELECT total FROM ventas WHERE id_venta=2);
UPDATE detalle_venta SET cantidad = cantidad + 1 WHERE id_detalle > 25;
INSERT @r SELECT '2 sumar 1 a cantidad (+40, +25)', (SELECT total FROM ventas WHERE id_venta=1), (SELECT total FROM ventas WHERE id_venta=2);
UPDATE detalle_venta SET id_venta = 2 WHERE id_detalle > 25 AND id_producto = 6;
INSERT @r SELECT '3 mover una fila (-30, +30)', (SELECT total FROM ventas WHERE id_venta=1), (SELECT total FROM ventas WHERE id_venta=2);
DELETE FROM detalle_venta WHERE id_detalle > 25;
INSERT @r SELECT '4 eliminar las 3 filas', (SELECT total FROM ventas WHERE id_venta=1), (SELECT total FROM ventas WHERE id_venta=2);
SELECT * FROM @r;
ROLLBACK;
GO
PRINT '== 4. Restricciones: cada sentencia debe ser rechazada ==';
DECLARE @p TABLE (n INT IDENTITY, prueba VARCHAR(40), s NVARCHAR(400));
INSERT @p VALUES
('Precio negativo',      N'UPDATE productos SET precio=-1 WHERE id_producto=1'),
('Stock negativo',       N'UPDATE productos SET stock=-1 WHERE id_producto=1'),
('Estado no permitido',  N'UPDATE productos SET estado=''OTRO'' WHERE id_producto=1'),
('Cantidad cero',        N'UPDATE detalle_venta SET cantidad=0 WHERE id_detalle=1'),
('Categoría duplicada',  N'INSERT INTO categorias(nombre) VALUES (N''computacion'')'),
('Cédula duplicada',     N'INSERT INTO clientes(nombre,cedula) VALUES (N''X'',N''0000000001'')'),
('Cliente inexistente',  N'INSERT INTO ventas(id_cliente) VALUES (999)'),
('Borrar padre con hijos', N'DELETE FROM categorias WHERE id_categoria=1');
DECLARE @o TABLE (prueba VARCHAR(40), resultado VARCHAR(20), error INT);
DECLARE @i INT = 1, @s NVARCHAR(400), @t VARCHAR(40);
WHILE @i <= 8
BEGIN
    SELECT @s = s, @t = prueba FROM @p WHERE n = @i;
    BEGIN TRY
        BEGIN TRANSACTION; EXEC (@s); ROLLBACK;
        INSERT @o VALUES (@t, 'ACEPTADA', NULL);
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        INSERT @o VALUES (@t, 'RECHAZADA', ERROR_NUMBER());
    END CATCH;
    SET @i += 1;
END;
SELECT * FROM @o;
GO
PRINT '== 5. Dos clientes con cédula NULL y valores por defecto ==';
BEGIN TRANSACTION;
INSERT INTO clientes(nombre) VALUES (N'Sin cédula A'),(N'Sin cédula B');
SELECT nombre, cedula, activo FROM clientes WHERE cedula IS NULL ORDER BY id_cliente;
ROLLBACK;
GO
