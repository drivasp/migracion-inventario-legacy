-- Pruebas de funcionamiento en Oracle (SQL*Plus o SQL Developer, usuario SYSTEM en la PDB).
-- Todo se revierte con ROLLBACK: los datos no cambian.
SET DEFINE OFF SERVEROUTPUT ON FEEDBACK OFF LINESIZE 130 PAGESIZE 50 TAB OFF
ALTER SESSION SET CURRENT_SCHEMA = inventario_legacy;
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';
COLUMN nombre FORMAT A16
COLUMN categoria FORMAT A14
COLUMN fecha FORMAT A20
COLUMN cedula FORMAT A10
PROMPT == 1. Vista (primeras 5 filas) ==
SELECT * FROM vista_inventario ORDER BY id_producto FETCH FIRST 5 ROWS ONLY;
PROMPT == 2. Procedimiento: ventas del cliente 1 ==
DECLARE
    c SYS_REFCURSOR;
    v ventas%ROWTYPE;
BEGIN
    consultar_ventas_cliente(1, c);
    DBMS_OUTPUT.PUT_LINE('id_venta  id_cliente  fecha                  total');
    LOOP
        FETCH c INTO v;
        EXIT WHEN c%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE(RPAD(v.id_venta,10) || RPAD(v.id_cliente,12) || v.fecha || TO_CHAR(v.total,'99990.00'));
    END LOOP;
    CLOSE c;
END;
/
PROMPT == 3. Triggers y columna calculada (ventas 1 y 2) ==
DECLARE
    PROCEDURE m(p VARCHAR2) IS a NUMBER; b NUMBER;
    BEGIN
        SELECT MAX(DECODE(id_venta,1,total)), MAX(DECODE(id_venta,2,total)) INTO a, b FROM ventas;
        DBMS_OUTPUT.PUT_LINE(RPAD(p,34) || TO_CHAR(a,'99990.00') || TO_CHAR(b,'99990.00'));
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD('paso',34) || '  venta_1  venta_2');
    m('0 inicial');
    INSERT INTO detalle_venta (id_venta,id_producto,cantidad,precio_unitario)
        SELECT 1,5,2,25 FROM dual UNION ALL SELECT 1,6,1,15 FROM dual UNION ALL SELECT 2,5,1,25 FROM dual;
    m('1 insertar 3 filas (+65, +25)');
    UPDATE detalle_venta SET cantidad = cantidad + 1 WHERE id_detalle > 25;
    m('2 sumar 1 a cantidad (+40, +25)');
    UPDATE detalle_venta SET id_venta = 2 WHERE id_detalle > 25 AND id_producto = 6;
    m('3 mover una fila (-30, +30)');
    DELETE FROM detalle_venta WHERE id_detalle > 25;
    m('4 eliminar las 3 filas');
    ROLLBACK;
END;
/
PROMPT == 4. Restricciones: cada sentencia debe ser rechazada ==
DECLARE
    PROCEDURE p(t VARCHAR2, s VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE s;
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE(RPAD(t,26) || 'ACEPTADA');
    EXCEPTION WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE(RPAD(t,26) || 'RECHAZADA  ORA' || TO_CHAR(SQLCODE,'FM00000'));
    END;
BEGIN
    p('Precio negativo',        'UPDATE productos SET precio=-1 WHERE id_producto=1');
    p('Stock negativo',         'UPDATE productos SET stock=-1 WHERE id_producto=1');
    p('Estado no permitido',    'UPDATE productos SET estado=''OTRO'' WHERE id_producto=1');
    p('Cantidad cero',          'UPDATE detalle_venta SET cantidad=0 WHERE id_detalle=1');
    p('Categoría duplicada',    'INSERT INTO categorias(nombre) VALUES (''computacion'')');
    p('Cédula duplicada',       'INSERT INTO clientes(nombre,cedula) VALUES (''X'',''0000000001'')');
    p('Cliente inexistente',    'INSERT INTO ventas(id_cliente) VALUES (999)');
    p('Borrar padre con hijos', 'DELETE FROM categorias WHERE id_categoria=1');
END;
/
PROMPT == 5. Dos clientes con cédula NULL y valores por defecto ==
INSERT INTO clientes(nombre) VALUES ('Sin cédula A');
INSERT INTO clientes(nombre) VALUES ('Sin cédula B');
SELECT nombre, cedula, activo FROM clientes WHERE cedula IS NULL ORDER BY id_cliente;
ROLLBACK;
