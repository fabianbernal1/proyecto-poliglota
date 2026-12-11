-- ============================================================
-- Script de prueba PostgreSQL: tienda con clientes, productos,
-- pedidos y detalle. Incluye función, procedimiento y consultas.
-- (Sin INSERT: los datos los genera el agente al poblar)
-- ============================================================

CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(120) UNIQUE,
    ciudad VARCHAR(80)
);

CREATE TABLE productos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    categoria VARCHAR(50),
    precio NUMERIC(10,2) NOT NULL CHECK (precio >= 0)
);

CREATE TABLE pedidos (
    id SERIAL PRIMARY KEY,
    cliente_id INT NOT NULL REFERENCES clientes(id),
    fecha DATE DEFAULT CURRENT_DATE,
    estado VARCHAR(30) DEFAULT 'PENDIENTE'
);

CREATE TABLE detalle_pedidos (
    id SERIAL PRIMARY KEY,
    pedido_id INT NOT NULL REFERENCES pedidos(id),
    producto_id INT NOT NULL REFERENCES productos(id),
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL
);

-- Función: total de un pedido
CREATE OR REPLACE FUNCTION total_pedido(p_id INT)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN (
        SELECT COALESCE(SUM(cantidad * precio_unitario), 0)
        FROM detalle_pedidos
        WHERE pedido_id = p_id
    );
END;
$$;

-- Procedimiento: aprobar un pedido
CREATE OR REPLACE PROCEDURE aprobar_pedido(p_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE pedidos SET estado = 'APROBADO' WHERE id = p_id;
END;
$$;

-- Llamada al procedimiento
CALL aprobar_pedido(1);

-- Consulta 1: pedidos por cliente (JOIN + agregación)
SELECT c.nombre, c.ciudad, COUNT(p.id) AS total_pedidos
FROM clientes c
LEFT JOIN pedidos p ON p.cliente_id = c.id
GROUP BY c.nombre, c.ciudad
ORDER BY total_pedidos DESC;

-- Consulta 2: productos más vendidos
SELECT pr.nombre, pr.categoria, SUM(d.cantidad) AS unidades_vendidas
FROM productos pr
JOIN detalle_pedidos d ON d.producto_id = pr.id
GROUP BY pr.nombre, pr.categoria
ORDER BY unidades_vendidas DESC;

-- Consulta 3: total por pedido usando la función
SELECT p.id AS pedido, c.nombre AS cliente, p.estado, total_pedido(p.id) AS total
FROM pedidos p
JOIN clientes c ON c.id = p.cliente_id
ORDER BY total DESC;

-- Consulta 4: estado del pedido 1 tras el CALL
SELECT id, estado FROM pedidos WHERE id = 1;
