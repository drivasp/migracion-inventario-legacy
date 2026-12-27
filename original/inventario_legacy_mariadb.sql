SET NAMES utf8mb4;
CREATE DATABASE inventario_legacy CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE inventario_legacy;
CREATE TABLE categorias(id_categoria INT AUTO_INCREMENT PRIMARY KEY,nombre VARCHAR(100) NOT NULL UNIQUE,descripcion TEXT) ENGINE=InnoDB;
CREATE TABLE proveedores(id_proveedor INT AUTO_INCREMENT PRIMARY KEY,nombre VARCHAR(150) NOT NULL,telefono VARCHAR(20),correo VARCHAR(100)) ENGINE=InnoDB;
CREATE TABLE clientes(id_cliente INT AUTO_INCREMENT PRIMARY KEY,nombre VARCHAR(150) NOT NULL,cedula VARCHAR(10) UNIQUE,correo VARCHAR(100),activo TINYINT(1) NOT NULL DEFAULT 1) ENGINE=InnoDB;
CREATE TABLE productos(id_producto INT AUTO_INCREMENT PRIMARY KEY,id_categoria INT NOT NULL,id_proveedor INT NOT NULL,nombre VARCHAR(150) NOT NULL,precio DECIMAL(10,2) NOT NULL CHECK(precio>=0),stock INT NOT NULL DEFAULT 0 CHECK(stock>=0),estado ENUM('ACTIVO','INACTIVO') NOT NULL DEFAULT 'ACTIVO',fecha_registro DATETIME DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(id_categoria) REFERENCES categorias(id_categoria),FOREIGN KEY(id_proveedor) REFERENCES proveedores(id_proveedor),INDEX idx_producto_nombre(nombre)) ENGINE=InnoDB;
CREATE TABLE ventas(id_venta INT AUTO_INCREMENT PRIMARY KEY,id_cliente INT NOT NULL,fecha DATETIME DEFAULT CURRENT_TIMESTAMP,total DECIMAL(12,2) NOT NULL DEFAULT 0,FOREIGN KEY(id_cliente) REFERENCES clientes(id_cliente),INDEX idx_venta_fecha(fecha)) ENGINE=InnoDB;
CREATE TABLE detalle_venta(id_detalle INT AUTO_INCREMENT PRIMARY KEY,id_venta INT NOT NULL,id_producto INT NOT NULL,cantidad INT NOT NULL CHECK(cantidad>0),precio_unitario DECIMAL(10,2) NOT NULL CHECK(precio_unitario>=0),subtotal DECIMAL(12,2) AS (cantidad*precio_unitario) STORED,FOREIGN KEY(id_venta) REFERENCES ventas(id_venta),FOREIGN KEY(id_producto) REFERENCES productos(id_producto)) ENGINE=InnoDB;
INSERT INTO categorias(nombre,descripcion) VALUES ('Computación','Equipos'),('Periféricos','Accesorios'),('Redes','Conectividad'),('Almacenamiento','Discos'),('Oficina','Suministros');
INSERT INTO proveedores(nombre,telefono,correo) VALUES ('Proveedor Andino','0990000001','p1@example.com'),('Tecnología Costa','0990000002','p2@example.com'),('Red Digital','0990000003','p3@example.com'),('Discos Ecuador','0990000004','p4@example.com'),('Oficina Central','0990000005',NULL);
INSERT INTO clientes(nombre,cedula,correo,activo) VALUES
('Cliente 01','0000000001','cliente1@example.com',1),
('Cliente 02','0000000002','cliente2@example.com',1),
('Cliente 03','0000000003','cliente3@example.com',1),
('Cliente 04','0000000004','cliente4@example.com',1),
('Cliente 05','0000000005','cliente5@example.com',1),
('Cliente 06','0000000006','cliente6@example.com',1),
('Cliente 07','0000000007','cliente7@example.com',1),
('Cliente 08','0000000008','cliente8@example.com',1),
('Cliente 09','0000000009','cliente9@example.com',1),
('Cliente 10','0000000010','cliente10@example.com',0);
INSERT INTO productos(id_categoria,id_proveedor,nombre,precio,stock,estado) VALUES
(1,1,'Laptop',650, 30,'ACTIVO'),
(1,1,'Monitor',150, 31,'ACTIVO'),
(1,1,'Mini PC',350, 32,'ACTIVO'),
(1,1,'Tablet',220, 33,'ACTIVO'),
(2,2,'Teclado',25, 34,'ACTIVO'),
(2,2,'Ratón',15, 35,'ACTIVO'),
(2,2,'Cámara web',40, 36,'ACTIVO'),
(2,2,'Audífonos',35, 37,'ACTIVO'),
(3,3,'Router',60, 38,'ACTIVO'),
(3,3,'Switch',45, 39,'ACTIVO'),
(3,3,'Cable de red',5, 40,'ACTIVO'),
(3,3,'Adaptador WiFi',20, 41,'ACTIVO'),
(4,4,'SSD 500 GB',55, 42,'ACTIVO'),
(4,4,'SSD 1 TB',90, 43,'ACTIVO'),
(4,4,'Disco externo',75, 44,'ACTIVO'),
(4,4,'Memoria USB',12, 45,'ACTIVO'),
(5,5,'Papel A4',6, 46,'ACTIVO'),
(5,5,'Grapadora',8, 47,'ACTIVO'),
(5,5,'Calculadora',18, 48,'ACTIVO'),
(5,5,'Carpeta',3, 49,'INACTIVO');
INSERT INTO ventas(id_cliente,fecha) VALUES
(1,'2026-12-01 10:00:00'),
(2,'2026-12-02 10:00:00'),
(3,'2026-12-03 10:00:00'),
(4,'2026-12-04 10:00:00'),
(5,'2026-12-05 10:00:00'),
(6,'2026-12-06 10:00:00'),
(7,'2026-12-07 10:00:00'),
(8,'2026-12-08 10:00:00'),
(9,'2026-12-09 10:00:00'),
(10,'2026-12-10 10:00:00');
INSERT INTO detalle_venta(id_venta,id_producto,cantidad,precio_unitario) VALUES
(1,1,1,650),
(2,2,2,150),
(3,3,3,350),
(4,4,1,220),
(5,5,2,25),
(6,6,3,15),
(7,7,1,40),
(8,8,2,35),
(9,9,3,60),
(10,10,1,45),
(1,11,2,5),
(2,12,3,20),
(3,13,1,55),
(4,14,2,90),
(5,15,3,75),
(6,16,1,12),
(7,17,2,6),
(8,18,3,8),
(9,19,1,18),
(10,20,2,3),
(1,1,3,650),
(2,2,1,150),
(3,3,2,350),
(4,4,3,220),
(5,5,1,25);
UPDATE ventas v SET total=(SELECT COALESCE(SUM(d.subtotal),0) FROM detalle_venta d WHERE d.id_venta=v.id_venta);
CREATE VIEW vista_inventario AS SELECT p.id_producto,p.nombre,c.nombre AS categoria,p.stock,p.precio,p.stock*p.precio AS valor FROM productos p JOIN categorias c ON p.id_categoria=c.id_categoria;
DELIMITER $$
CREATE PROCEDURE consultar_ventas_cliente(IN p_cliente INT)
BEGIN
 SELECT * FROM ventas WHERE id_cliente=p_cliente ORDER BY fecha;
END$$
CREATE TRIGGER trg_detalle_insert AFTER INSERT ON detalle_venta FOR EACH ROW
BEGIN
 UPDATE ventas SET total=total+NEW.subtotal WHERE id_venta=NEW.id_venta;
END$$
CREATE TRIGGER trg_detalle_delete AFTER DELETE ON detalle_venta FOR EACH ROW
BEGIN
 UPDATE ventas SET total=total-OLD.subtotal WHERE id_venta=OLD.id_venta;
END$$
CREATE TRIGGER trg_detalle_update AFTER UPDATE ON detalle_venta FOR EACH ROW
BEGIN
 UPDATE ventas SET total=total-OLD.subtotal WHERE id_venta=OLD.id_venta;
 UPDATE ventas SET total=total+NEW.subtotal WHERE id_venta=NEW.id_venta;
END$$
DELIMITER ;
SELECT 'categorias' AS tabla,COUNT(*) AS registros FROM categorias UNION ALL SELECT 'proveedores',COUNT(*) FROM proveedores UNION ALL SELECT 'clientes',COUNT(*) FROM clientes UNION ALL SELECT 'productos',COUNT(*) FROM productos UNION ALL SELECT 'ventas',COUNT(*) FROM ventas UNION ALL SELECT 'detalle_venta',COUNT(*) FROM detalle_venta;
SELECT SUM(total) AS total_ventas FROM ventas;
SELECT SUM(stock*precio) AS valor_inventario FROM productos;
