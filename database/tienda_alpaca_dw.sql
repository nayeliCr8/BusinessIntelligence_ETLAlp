-- =====================================================
-- DATA WAREHOUSE - TIENDA DE TRAJES DE ALPACA PERÚ
-- =====================================================

-- Crear base de datos
CREATE DATABASE IF NOT EXISTS tienda_alpaca_dw;
USE tienda_alpaca_dw;

-- =====================================================
-- DROP TABLES IN CORRECT ORDER (FACT TABLE FIRST)
-- =====================================================
DROP TABLE IF EXISTS fact_ventas;
DROP TABLE IF EXISTS dim_clientes;
DROP TABLE IF EXISTS dim_productos;
DROP TABLE IF EXISTS dim_tiempo;
DROP TABLE IF EXISTS dim_empleados;

-- =====================================================
-- TABLA 1: DIMENSIÓN CLIENTES
-- =====================================================
CREATE TABLE dim_clientes (
    id_cliente INT PRIMARY KEY AUTO_INCREMENT,
    nombre_completo VARCHAR(100) NOT NULL,
    email VARCHAR(80),
    telefono VARCHAR(15),
    departamento VARCHAR(30),
    provincia VARCHAR(30),
    distrito VARCHAR(30),
    tipo_cliente ENUM('Nacional', 'Extranjero', 'Corporativo') DEFAULT 'Nacional',
    fecha_registro DATE,
    estado_cliente ENUM('Activo', 'Inactivo') DEFAULT 'Activo'
);

-- =====================================================
-- TABLA 2: DIMENSIÓN PRODUCTOS
-- =====================================================
CREATE TABLE dim_productos (
    id_producto INT PRIMARY KEY AUTO_INCREMENT,
    nombre_producto VARCHAR(100) NOT NULL,
    categoria ENUM('Sacos', 'Pantalones', 'Chalecos', 'Abrigos', 'Accesorios') NOT NULL,
    tipo_alpaca ENUM('Alpaca Huacaya', 'Alpaca Suri', 'Baby Alpaca', 'Royal Alpaca') NOT NULL,
    color VARCHAR(30),
    talla ENUM('XS', 'S', 'M', 'L', 'XL', 'XXL') NOT NULL,
    precio_unitario DECIMAL(8,2) NOT NULL,
    costo_produccion DECIMAL(8,2) NOT NULL,
    proveedor VARCHAR(50),
    fecha_creacion DATE,
    estado_producto ENUM('Activo', 'Descontinuado') DEFAULT 'Activo'
);

-- =====================================================
-- TABLA 3: DIMENSIÓN TIEMPO
-- =====================================================
CREATE TABLE dim_tiempo (
    id_fecha INT PRIMARY KEY,
    fecha DATE NOT NULL,
    año INT NOT NULL,
    mes INT NOT NULL,
    trimestre INT NOT NULL,
    nombre_mes VARCHAR(20) NOT NULL,
    dia_semana INT NOT NULL,
    nombre_dia_semana VARCHAR(20) NOT NULL,
    semana_año INT NOT NULL,
    es_fin_semana BOOLEAN DEFAULT FALSE,
    es_feriado BOOLEAN DEFAULT FALSE,
    temporada ENUM('Verano', 'Otoño', 'Invierno', 'Primavera') NOT NULL
);

-- =====================================================
-- TABLA 4: DIMENSIÓN EMPLEADOS
-- =====================================================
CREATE TABLE dim_empleados (
    id_empleado INT PRIMARY KEY AUTO_INCREMENT,
    nombre_empleado VARCHAR(100) NOT NULL,
    cargo ENUM('Vendedor', 'Supervisor', 'Gerente', 'Cajero', 'Almacenero') NOT NULL,
    sucursal VARCHAR(50) NOT NULL,
    departamento_sucursal VARCHAR(30) NOT NULL,
    comision_porcentaje DECIMAL(5,2) DEFAULT 3.00,
    fecha_contratacion DATE,
    salario_base DECIMAL(8,2),
    estado_empleado ENUM('Activo', 'Inactivo', 'Vacaciones') DEFAULT 'Activo'
);

-- =====================================================
-- TABLA 5: TABLA DE HECHOS - VENTAS
-- =====================================================
CREATE TABLE fact_ventas (
    id_venta INT PRIMARY KEY AUTO_INCREMENT,
    id_cliente INT NOT NULL,
    id_producto INT NOT NULL,
    id_fecha INT NOT NULL,
    id_empleado INT NOT NULL,
    numero_factura VARCHAR(20) NOT NULL,
    cantidad_vendida INT NOT NULL,
    precio_venta_unitario DECIMAL(8,2) NOT NULL,
    descuento_aplicado DECIMAL(8,2) DEFAULT 0.00,
    impuesto_igv DECIMAL(8,2) NOT NULL,
    total_venta DECIMAL(10,2) NOT NULL,
    costo_total DECIMAL(10,2) NOT NULL,
    utilidad_bruta DECIMAL(10,2) NOT NULL,
    metodo_pago ENUM('Efectivo', 'Tarjeta Crédito', 'Tarjeta Débito', 'Transferencia', 'Yape', 'Plin') NOT NULL,
    canal_venta ENUM('Tienda Física', 'Online', 'WhatsApp', 'Teléfono') NOT NULL,
    FOREIGN KEY (id_cliente) REFERENCES dim_clientes(id_cliente),
    FOREIGN KEY (id_producto) REFERENCES dim_productos(id_producto),
    FOREIGN KEY (id_fecha) REFERENCES dim_tiempo(id_fecha),
    FOREIGN KEY (id_empleado) REFERENCES dim_empleados(id_empleado)
);


-- DIMENSIÓN TIEMPO (2022-2024)
INSERT INTO dim_tiempo (id_fecha, fecha, año, mes, trimestre, nombre_mes, dia_semana, nombre_dia_semana, semana_año, es_fin_semana, es_feriado, temporada)
SELECT 
    YEAR(fecha) * 10000 + MONTH(fecha) * 100 + DAY(fecha) as id_fecha,
    fecha,
    YEAR(fecha) as año,
    MONTH(fecha) as mes,
    QUARTER(fecha) as trimestre,
    CASE MONTH(fecha)
        WHEN 1 THEN 'Enero' WHEN 2 THEN 'Febrero' WHEN 3 THEN 'Marzo'
        WHEN 4 THEN 'Abril' WHEN 5 THEN 'Mayo' WHEN 6 THEN 'Junio'
        WHEN 7 THEN 'Julio' WHEN 8 THEN 'Agosto' WHEN 9 THEN 'Septiembre'
        WHEN 10 THEN 'Octubre' WHEN 11 THEN 'Noviembre' WHEN 12 THEN 'Diciembre'
    END as nombre_mes,
    DAYOFWEEK(fecha) as dia_semana,
    CASE DAYOFWEEK(fecha)
        WHEN 1 THEN 'Domingo' WHEN 2 THEN 'Lunes' WHEN 3 THEN 'Martes'
        WHEN 4 THEN 'Miércoles' WHEN 5 THEN 'Jueves' WHEN 6 THEN 'Viernes' WHEN 7 THEN 'Sábado'
    END as nombre_dia_semana,
    WEEK(fecha) as semana_año,
    CASE WHEN DAYOFWEEK(fecha) IN (1,7) THEN TRUE ELSE FALSE END as es_fin_semana,
    CASE 
        WHEN MONTH(fecha) = 1 AND DAY(fecha) = 1 THEN TRUE
        WHEN MONTH(fecha) = 7 AND DAY(fecha) = 28 THEN TRUE
        WHEN MONTH(fecha) = 12 AND DAY(fecha) = 25 THEN TRUE
        ELSE FALSE
    END as es_feriado,
    CASE 
        WHEN MONTH(fecha) IN (12,1,2) THEN 'Verano'
        WHEN MONTH(fecha) IN (3,4,5) THEN 'Otoño'
        WHEN MONTH(fecha) IN (6,7,8) THEN 'Invierno'
        ELSE 'Primavera'
    END as temporada
FROM (
    SELECT DATE('2022-01-01') + INTERVAL n DAY as fecha
    FROM (
        SELECT a.N + b.N * 10 + c.N * 100 + d.N * 1000 as n
        FROM (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) a
        CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) b
        CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) c
        CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2) d
        ORDER BY n
    ) numbers
    WHERE DATE('2022-01-01') + INTERVAL n DAY <= '2024-12-31'
) dates;

-- DIMENSIÓN CLIENTES (1,500 registros)
INSERT INTO dim_clientes (nombre_completo, email, telefono, departamento, provincia, distrito, tipo_cliente, fecha_registro, estado_cliente)
SELECT 
    CONCAT(
        CASE (id % 20)
            WHEN 0 THEN 'María' WHEN 1 THEN 'Carlos' WHEN 2 THEN 'Ana' WHEN 3 THEN 'Jorge'
            WHEN 4 THEN 'Carmen' WHEN 5 THEN 'Luis' WHEN 6 THEN 'Rosa' WHEN 7 THEN 'Miguel'
            WHEN 8 THEN 'Patricia' WHEN 9 THEN 'Roberto' WHEN 10 THEN 'Elena' WHEN 11 THEN 'Fernando'
            WHEN 12 THEN 'Claudia' WHEN 13 THEN 'Ricardo' WHEN 14 THEN 'Susana' WHEN 15 THEN 'Pedro'
            WHEN 16 THEN 'Mónica' WHEN 17 THEN 'Andrés' WHEN 18 THEN 'Isabel' ELSE 'Diego'
        END, ' ',
        CASE (id % 15)
            WHEN 0 THEN 'García' WHEN 1 THEN 'Rodríguez' WHEN 2 THEN 'López' WHEN 3 THEN 'Martínez'
            WHEN 4 THEN 'González' WHEN 5 THEN 'Pérez' WHEN 6 THEN 'Sánchez' WHEN 7 THEN 'Ramírez'
            WHEN 8 THEN 'Cruz' WHEN 9 THEN 'Flores' WHEN 10 THEN 'Gómez' WHEN 11 THEN 'Díaz'
            WHEN 12 THEN 'Herrera' WHEN 13 THEN 'Jiménez' ELSE 'Morales'
        END, ' ',
        CASE (id % 12)
            WHEN 0 THEN 'Vargas' WHEN 1 THEN 'Castillo' WHEN 2 THEN 'Mendoza' WHEN 3 THEN 'Rojas'
            WHEN 4 THEN 'Torres' WHEN 5 THEN 'Aguilar' WHEN 6 THEN 'Gutiérrez' WHEN 7 THEN 'Ortiz'
            WHEN 8 THEN 'Silva' WHEN 9 THEN 'Vega' WHEN 10 THEN 'Ramos' ELSE 'Medina'
        END
    ) as nombre_completo,
    CONCAT('cliente', id, '@email.com') as email,
    CONCAT('9', LPAD(FLOOR(10000000 + RAND() * 89999999), 8, '0')) as telefono,
    CASE (id % 10)
        WHEN 0 THEN 'Lima' WHEN 1 THEN 'Arequipa' WHEN 2 THEN 'Cusco' WHEN 3 THEN 'La Libertad'
        WHEN 4 THEN 'Piura' WHEN 5 THEN 'Lambayeque' WHEN 6 THEN 'Junín' WHEN 7 THEN 'Ica'
        WHEN 8 THEN 'Ancash' ELSE 'Cajamarca'
    END as departamento,
    CASE (id % 8)
        WHEN 0 THEN 'Lima' WHEN 1 THEN 'Arequipa' WHEN 2 THEN 'Cusco' WHEN 3 THEN 'Trujillo'
        WHEN 4 THEN 'Piura' WHEN 5 THEN 'Chiclayo' WHEN 6 THEN 'Huancayo' ELSE 'Ica'
    END as provincia,
    CASE (id % 12)
        WHEN 0 THEN 'Miraflores' WHEN 1 THEN 'San Isidro' WHEN 2 THEN 'Surco' WHEN 3 THEN 'La Molina'
        WHEN 4 THEN 'Barranco' WHEN 5 THEN 'Pueblo Libre' WHEN 6 THEN 'Magdalena' WHEN 7 THEN 'Jesús María'
        WHEN 8 THEN 'Lince' WHEN 9 THEN 'Breña' WHEN 10 THEN 'Cercado' ELSE 'San Miguel'
    END as distrito,
    CASE 
        WHEN id % 10 < 7 THEN 'Nacional'
        WHEN id % 10 < 9 THEN 'Extranjero'
        ELSE 'Corporativo'
    END as tipo_cliente,
    DATE('2022-01-01') + INTERVAL FLOOR(RAND() * 1095) DAY as fecha_registro,
    CASE WHEN id % 20 = 0 THEN 'Inactivo' ELSE 'Activo' END as estado_cliente
FROM (
    SELECT a.N + b.N * 10 + c.N * 100 + d.N * 1000 as id
    FROM (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) a
    CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) b
    CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) c
    CROSS JOIN (SELECT 0 as N UNION SELECT 1) d
    WHERE a.N + b.N * 10 + c.N * 100 + d.N * 1000 < 1500
) numbers;

-- DIMENSIÓN PRODUCTOS (300 registros)
INSERT INTO dim_productos (nombre_producto, categoria, tipo_alpaca, color, talla, precio_unitario, costo_produccion, proveedor, fecha_creacion, estado_producto)
SELECT 
    CONCAT(
        categoria, ' ',
        tipo_alpaca, ' ',
        color, ' - ',
        talla
    ) as nombre_producto,
    categoria,
    tipo_alpaca,
    color,
    talla,
    CASE categoria
        WHEN 'Sacos' THEN ROUND(800 + (RAND() * 1200), 2)
        WHEN 'Pantalones' THEN ROUND(400 + (RAND() * 600), 2)
        WHEN 'Chalecos' THEN ROUND(300 + (RAND() * 400), 2)
        WHEN 'Abrigos' THEN ROUND(1000 + (RAND() * 1500), 2)
        ELSE ROUND(150 + (RAND() * 250), 2)
    END as precio_unitario,
    CASE categoria
        WHEN 'Sacos' THEN ROUND(400 + (RAND() * 600), 2)
        WHEN 'Pantalones' THEN ROUND(200 + (RAND() * 300), 2)
        WHEN 'Chalecos' THEN ROUND(150 + (RAND() * 200), 2)
        WHEN 'Abrigos' THEN ROUND(500 + (RAND() * 750), 2)
        ELSE ROUND(75 + (RAND() * 125), 2)
    END as costo_produccion,
    CASE (ROW_NUMBER() OVER() % 8)
        WHEN 0 THEN 'Alpaca del Perú S.A.'
        WHEN 1 THEN 'Textiles Andinos EIRL'
        WHEN 2 THEN 'Corporación Alpaca'
        WHEN 3 THEN 'Hilandería Cusco'
        WHEN 4 THEN 'Manufacturas Arequipa'
        WHEN 5 THEN 'Alpaca Premium SAC'
        WHEN 6 THEN 'Textil Inca'
        ELSE 'Fibras del Sur'
    END as proveedor,
    DATE('2022-01-01') + INTERVAL FLOOR(RAND() * 730) DAY as fecha_creacion,
    CASE WHEN ROW_NUMBER() OVER() % 15 = 0 THEN 'Descontinuado' ELSE 'Activo' END as estado_producto
FROM (
    SELECT 
        CASE (cat.n)
            WHEN 0 THEN 'Sacos' WHEN 1 THEN 'Pantalones' WHEN 2 THEN 'Chalecos'
            WHEN 3 THEN 'Abrigos' ELSE 'Accesorios'
        END as categoria,
        CASE (tipo.n)
            WHEN 0 THEN 'Alpaca Huacaya' WHEN 1 THEN 'Alpaca Suri'
            WHEN 2 THEN 'Baby Alpaca' ELSE 'Royal Alpaca'
        END as tipo_alpaca,
        CASE (color.n)
            WHEN 0 THEN 'Natural' WHEN 1 THEN 'Marrón' WHEN 2 THEN 'Negro'
            WHEN 3 THEN 'Gris' WHEN 4 THEN 'Blanco' ELSE 'Beige'
        END as color,
        CASE (talla.n)
            WHEN 0 THEN 'XS' WHEN 1 THEN 'S' WHEN 2 THEN 'M'
            WHEN 3 THEN 'L' WHEN 4 THEN 'XL' ELSE 'XXL'
        END as talla
    FROM 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4) cat
    CROSS JOIN 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3) tipo
    CROSS JOIN 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5) color
    CROSS JOIN 
        (SELECT 0 as n UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5) talla
) combinations
LIMIT 300;

-- DIMENSIÓN EMPLEADOS (50 registros)
INSERT INTO dim_empleados (nombre_empleado, cargo, sucursal, departamento_sucursal, comision_porcentaje, fecha_contratacion, salario_base, estado_empleado)
SELECT 
    CONCAT(
        CASE (id % 25)
            WHEN 0 THEN 'Juan' WHEN 1 THEN 'María' WHEN 2 THEN 'Carlos' WHEN 3 THEN 'Ana'
            WHEN 4 THEN 'Luis' WHEN 5 THEN 'Carmen' WHEN 6 THEN 'Miguel' WHEN 7 THEN 'Rosa'
            WHEN 8 THEN 'Jorge' WHEN 9 THEN 'Patricia' WHEN 10 THEN 'Roberto' WHEN 11 THEN 'Elena'
            WHEN 12 THEN 'Fernando' WHEN 13 THEN 'Claudia' WHEN 14 THEN 'Ricardo' WHEN 15 THEN 'Susana'
            WHEN 16 THEN 'Pedro' WHEN 17 THEN 'Mónica' WHEN 18 THEN 'Andrés' WHEN 19 THEN 'Isabel'
            WHEN 20 THEN 'Diego' WHEN 21 THEN 'Lucía' WHEN 22 THEN 'Raúl' WHEN 23 THEN 'Valeria'
            ELSE 'Sebastián'
        END, ' ',
        CASE (id % 15)
            WHEN 0 THEN 'Quispe' WHEN 1 THEN 'Mamani' WHEN 2 THEN 'Condori' WHEN 3 THEN 'Huamán'
            WHEN 4 THEN 'Ccahuana' WHEN 5 THEN 'Apaza' WHEN 6 THEN 'Choque' WHEN 7 THEN 'Inca'
            WHEN 8 THEN 'Poma' WHEN 9 THEN 'Yupanqui' WHEN 10 THEN 'Taype' WHEN 11 THEN 'Vilca'
            WHEN 12 THEN 'Soto' WHEN 13 THEN 'Alarco' ELSE 'Benavides'
        END
    ) as nombre_empleado,
    CASE (id % 5)
        WHEN 0 THEN 'Vendedor' WHEN 1 THEN 'Supervisor' WHEN 2 THEN 'Gerente'
        WHEN 3 THEN 'Cajero' ELSE 'Almacenero'
    END as cargo,
    CASE (id % 8)
        WHEN 0 THEN 'Lima Centro' WHEN 1 THEN 'Miraflores' WHEN 2 THEN 'San Isidro'
        WHEN 3 THEN 'Arequipa Centro' WHEN 4 THEN 'Cusco Plaza' WHEN 5 THEN 'Trujillo Mall'
        WHEN 6 THEN 'Piura Centro' ELSE 'Chiclayo Real Plaza'
    END as sucursal,
    CASE (id % 8)
        WHEN 0 THEN 'Lima' WHEN 1 THEN 'Lima' WHEN 2 THEN 'Lima'
        WHEN 3 THEN 'Arequipa' WHEN 4 THEN 'Cusco' WHEN 5 THEN 'La Libertad'
        WHEN 6 THEN 'Piura' ELSE 'Lambayeque'
    END as departamento_sucursal,
    CASE (id % 5)
        WHEN 0 THEN 4.00 WHEN 1 THEN 2.50 WHEN 2 THEN 1.00
        WHEN 3 THEN 2.00 ELSE 1.50
    END as comision_porcentaje,
    DATE('2022-01-01') + INTERVAL FLOOR(RAND() * 600) DAY as fecha_contratacion,
    CASE (id % 5)
        WHEN 0 THEN ROUND(1200 + (RAND() * 800), 2)  -- Vendedor
        WHEN 1 THEN ROUND(2500 + (RAND() * 1000), 2) -- Supervisor
        WHEN 2 THEN ROUND(5000 + (RAND() * 2000), 2) -- Gerente
        WHEN 3 THEN ROUND(1100 + (RAND() * 400), 2)  -- Cajero
        ELSE ROUND(1000 + (RAND() * 300), 2)         -- Almacenero
    END as salario_base,
    CASE 
        WHEN id % 25 = 0 THEN 'Inactivo'
        WHEN id % 20 = 0 THEN 'Vacaciones'
        ELSE 'Activo'
    END as estado_empleado
FROM (
    SELECT a.N + b.N * 10 as id
    FROM (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) a
    CROSS JOIN (SELECT 0 as N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4) b
    WHERE a.N + b.N * 10 < 50
) numbers;

-- TABLA DE HECHOS - VENTAS (8,150 registros para llegar a ~10,000 total)
INSERT INTO fact_ventas (id_cliente, id_producto, id_fecha, id_empleado, numero_factura, cantidad_vendida, precio_venta_unitario, descuento_aplicado, impuesto_igv, total_venta, costo_total, utilidad_bruta, metodo_pago, canal_venta)
SELECT 
    id_cliente,
    id_producto,
    id_fecha,
    id_empleado,
    numero_factura,
    cantidad_vendida,
    precio_producto as precio_venta_unitario,
    descuento_aplicado,
    ROUND((precio_producto - descuento_aplicado) * cantidad_vendida * 0.18, 2) as impuesto_igv,
    ROUND((precio_producto - descuento_aplicado) * cantidad_vendida * 1.18, 2) as total_venta,
    ROUND(costo_producto * cantidad_vendida, 2) as costo_total,
    ROUND(((precio_producto - descuento_aplicado) * cantidad_vendida * 1.18) - (costo_producto * cantidad_vendida), 2) as utilidad_bruta,
    metodo_pago,
    canal_venta
FROM (
    SELECT 
        1 + (FLOOR(RAND() * 1500)) as id_cliente,
        1 + (FLOOR(RAND() * 300)) as id_producto,
        t.id_fecha,
        1 + (FLOOR(RAND() * 50)) as id_empleado,
        CONCAT('F', YEAR(t.fecha), LPAD(FLOOR(1 + RAND() * 999999), 6, '0')) as numero_factura,
        1 + FLOOR(RAND() * 3) as cantidad_vendida,
        CASE 
            WHEN RAND() < 0.2 THEN 800 + (RAND() * 1200)   -- Sacos
            WHEN RAND() < 0.4 THEN 400 + (RAND() * 600)    -- Pantalones
            WHEN RAND() < 0.6 THEN 300 + (RAND() * 400)    -- Chalecos
            WHEN RAND() < 0.8 THEN 1000 + (RAND() * 1500)  -- Abrigos
            ELSE 150 + (RAND() * 250)                      -- Accesorios
        END as precio_producto,
        CASE 
            WHEN RAND() < 0.2 THEN 400 + (RAND() * 600)    -- Sacos
            WHEN RAND() < 0.4 THEN 200 + (RAND() * 300)    -- Pantalones
            WHEN RAND() < 0.6 THEN 150 + (RAND() * 200)    -- Chalecos
            WHEN RAND() < 0.8 THEN 500 + (RAND() * 750)    -- Abrigos
            ELSE 75 + (RAND() * 125)                       -- Accesorios
        END as costo_producto,
        CASE 
            WHEN RAND() < 0.7 THEN 0.00
            WHEN RAND() < 0.9 THEN ROUND((CASE 
                WHEN RAND() < 0.2 THEN 800 + (RAND() * 1200)   
                WHEN RAND() < 0.4 THEN 400 + (RAND() * 600)    
                WHEN RAND() < 0.6 THEN 300 + (RAND() * 400)    
                WHEN RAND() < 0.8 THEN 1000 + (RAND() * 1500)  
                ELSE 150 + (RAND() * 250)                      
            END) * 0.05, 2)
            ELSE ROUND((CASE 
                WHEN RAND() < 0.2 THEN 800 + (RAND() * 1200)   
                WHEN RAND() < 0.4 THEN 400 + (RAND() * 600)    
                WHEN RAND() < 0.6 THEN 300 + (RAND() * 400)    
                WHEN RAND() < 0.8 THEN 1000 + (RAND() * 1500)  
                ELSE 150 + (RAND() * 250)                      
            END) * 0.10, 2)
        END as descuento_aplicado,
        CASE (FLOOR(RAND() * 6))
            WHEN 0 THEN 'Efectivo' WHEN 1 THEN 'Tarjeta Crédito' WHEN 2 THEN 'Tarjeta Débito'
            WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape' ELSE 'Plin'
        END as metodo_pago,
        CASE (FLOOR(RAND() * 4))
            WHEN 0 THEN 'Tienda Física' WHEN 1 THEN 'Online'
            WHEN 2 THEN 'WhatsApp' ELSE 'Teléfono'
        END as canal_venta
    FROM dim_tiempo t
    WHERE t.fecha BETWEEN '2022-01-01' AND '2024-12-31'
    AND RAND() < 0.08  -- Para generar aproximadamente 8,150 registros
) ventas_data;

-- =====================================================
-- ÍNDICES PARA OPTIMIZAR CONSULTAS
-- =====================================================
CREATE INDEX idx_ventas_fecha ON fact_ventas(id_fecha);
CREATE INDEX idx_ventas_cliente ON fact_ventas(id_cliente);
CREATE INDEX idx_ventas_producto ON fact_ventas(id_producto);
CREATE INDEX idx_ventas_empleado ON fact_ventas(id_empleado);
CREATE INDEX idx_tiempo_fecha ON dim_tiempo(fecha);
CREATE INDEX idx_tiempo_mes_año ON dim_tiempo(año, mes);
CREATE INDEX idx_clientes_departamento ON dim_clientes(departamento);
CREATE INDEX idx_productos_categoria ON dim_productos(categoria);
CREATE INDEX idx_empleados_sucursal ON dim_empleados(sucursal);