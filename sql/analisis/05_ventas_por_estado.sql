-- =============================================================
-- 05 · Ventas por estado (región)
-- Pregunta  ¿Qué estados concentran las ventas y cuál es su ticket promedio?
-- Técnica   JOIN (en la vista), RANK(), participación y acumulado
-- =============================================================
WITH por_estado AS (
    SELECT customer_state                    AS estado,
           COUNT(*)                          AS pedidos,
           COUNT(DISTINCT customer_unique_id) AS clientes,
           SUM(items_value)                  AS ventas
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
    GROUP BY customer_state
)
SELECT
    RANK() OVER (ORDER BY ventas DESC)                     AS ranking,
    estado,
    pedidos,
    clientes,
    ventas,
    ROUND(ventas / pedidos, 2)                             AS ticket_promedio,
    ROUND(100.0 * ventas / SUM(ventas) OVER (), 2)         AS pct_ventas,
    ROUND(100.0 * SUM(ventas) OVER (ORDER BY ventas DESC)
                / SUM(ventas) OVER (), 2)                  AS pct_acumulado
FROM por_estado
ORDER BY ranking;
