-- =============================================================
-- 03 · Variación mensual y contra el mismo mes del año anterior
-- Pregunta  ¿Cuánto crecen o caen las ventas respecto al mes anterior
--           y respecto al mismo mes de 2017?
-- Técnica   LAG() para traer el valor de filas anteriores
--           LAG(ventas, 1)  = mes anterior
--           LAG(ventas, 12) = mismo mes del año anterior
-- =============================================================
WITH mensual AS (
    SELECT DATE_TRUNC('month', purchase_date)::date AS mes,
           SUM(items_value)                         AS ventas
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
    GROUP BY 1
)
SELECT
    mes,
    ventas,
    LAG(ventas, 1)  OVER (ORDER BY mes)                         AS ventas_mes_anterior,
    ROUND(100.0 * (ventas / LAG(ventas, 1) OVER (ORDER BY mes) - 1), 1)  AS pct_vs_mes_anterior,
    LAG(ventas, 12) OVER (ORDER BY mes)                         AS ventas_anio_anterior,
    ROUND(100.0 * (ventas / LAG(ventas, 12) OVER (ORDER BY mes) - 1), 1) AS pct_vs_anio_anterior
FROM mensual
ORDER BY mes;
