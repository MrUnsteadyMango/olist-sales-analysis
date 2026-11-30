-- =============================================================
-- 01 · KPIs generales
-- Pregunta  ¿Cuánto se vendió, cuántos pedidos y clientes hubo,
--           cuál es el ticket promedio y cuántos clientes recompran?
-- Técnica   agregaciones, COUNT(DISTINCT), FILTER, subconsulta
-- Filtro    pedidos entregados entre ene 2017 y ago 2018
-- =============================================================
WITH pedidos AS (
    SELECT *
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
),
por_cliente AS (
    SELECT customer_unique_id, COUNT(*) AS n_pedidos
    FROM pedidos
    GROUP BY customer_unique_id
)
SELECT
    SUM(items_value)                                 AS ventas,
    SUM(freight_value)                               AS flete,
    COUNT(*)                                         AS pedidos,
    COUNT(DISTINCT customer_unique_id)               AS clientes,
    ROUND(SUM(items_value) / COUNT(*), 2)            AS ticket_promedio,
    ROUND(AVG(n_items), 2)                           AS items_por_pedido,
    (SELECT COUNT(*) FROM por_cliente WHERE n_pedidos >= 2)          AS clientes_que_recompran,
    ROUND(100.0 * (SELECT COUNT(*) FROM por_cliente WHERE n_pedidos >= 2)
                / (SELECT COUNT(*) FROM por_cliente), 2)             AS pct_recompra
FROM pedidos;
