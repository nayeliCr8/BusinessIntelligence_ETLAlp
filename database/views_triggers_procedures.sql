USE tienda_alpaca_dw;

-- VIEW: Vista de ventas con información completa
CREATE VIEW vista_ventas_completas AS
SELECT 
    v.id_venta,
    v.numero_factura,
    v.fecha_venta,
    c.nombre_completo as cliente,
    c.tipo_cliente,
    p.nombre_producto,
    p.categoria,
    p.tipo_alpaca,
    e.nombre_empleado,
    e.sucursal,
    v.cantidad_vendida,
    v.precio_venta_unitario,
    v.descuento_aplicado,
    v.total_venta,
    v.utilidad_bruta,
    v.metodo_pago,
    v.canal_venta
FROM fact_ventas v
JOIN dim_clientes c ON v.id_cliente = c.id_cliente
JOIN dim_productos p ON v.id_producto = p.id_producto
JOIN dim_empleados e ON v.id_empleado = e.id_empleado
JOIN dim_tiempo t ON v.id_fecha = t.id_fecha;

-- TRIGGER: Actualizar stock después de una venta
DELIMITER //
CREATE TRIGGER after_venta_insert
AFTER INSERT ON fact_ventas
FOR EACH ROW
BEGIN
    -- Registrar en tabla de auditoría
    INSERT INTO auditoria_ventas (id_venta, accion, fecha_accion, usuario)
    VALUES (NEW.id_venta, 'INSERT', NOW(), CURRENT_USER());
END;
//
DELIMITER ;

-- PROCEDURE: Calcular métricas de ventas por período
DELIMITER //
CREATE PROCEDURE sp_calcular_metricas_ventas(
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    SELECT 
        t.nombre_mes,
        t.año,
        COUNT(v.id_venta) as total_ventas,
        SUM(v.total_venta) as ingresos_totales,
        SUM(v.utilidad_bruta) as utilidad_bruta_total,
        AVG(v.total_venta) as ticket_promedio,
        SUM(v.cantidad_vendida) as unidades_vendidas
    FROM fact_ventas v
    JOIN dim_tiempo t ON v.id_fecha = t.id_fecha
    WHERE t.fecha BETWEEN p_fecha_inicio AND p_fecha_fin
    GROUP BY t.mes, t.año, t.nombre_mes
    ORDER BY t.año, t.mes;
END;
//
DELIMITER ;

-- PROCEDURE: Obtener top clientes
DELIMITER //
CREATE PROCEDURE sp_top_clientes(
    IN p_limite INT,
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    SELECT 
        c.nombre_completo,
        c.tipo_cliente,
        c.departamento,
        COUNT(v.id_venta) as total_compras,
        SUM(v.total_venta) as monto_total_gastado
    FROM fact_ventas v
    JOIN dim_clientes c ON v.id_cliente = c.id_cliente
    JOIN dim_tiempo t ON v.id_fecha = t.id_fecha
    WHERE t.fecha BETWEEN p_fecha_inicio AND p_fecha_fin
    GROUP BY c.id_cliente
    ORDER BY monto_total_gastado DESC
    LIMIT p_limite;
END;
//
DELIMITER ;

-- Tabla de auditoría (necesaria para el trigger)
CREATE TABLE IF NOT EXISTS auditoria_ventas (
    id_auditoria INT PRIMARY KEY AUTO_INCREMENT,
    id_venta INT NOT NULL,
    accion VARCHAR(20) NOT NULL,
    fecha_accion DATETIME NOT NULL,
    usuario VARCHAR(50) NOT NULL
);