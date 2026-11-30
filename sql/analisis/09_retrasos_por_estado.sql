-- =============================================================
-- 09 · Entregas y retrasos por estado
-- Pregunta  ¿En qué estados se entrega más tarde y qué tan tarde?
-- Técnica   AVG con CASE, FILTER, RANK()
-- Notas     solo pedidos con entrega válida (se excluyen los 8 sin fecha)
--           delay_days > 0 significa que llegó después de la fecha estimada
-- =============================================================
WITH por_estado AS (
    SELECT customer_state                                         AS estado,
           COUNT(*)                                               AS pedidos,
           ROUND(AVG(delivery_days), 1)                           AS dias_entrega_promedio,
           ROUND(100.0 * AVG(on_time::int), 2)                    AS pct_a_tiempo,
           COUNT(*) FILTER (WHERE NOT on_time)                    AS pedidos_tarde,
           ROUND(AVG(delay_days) FILTER (WHERE NOT on_time), 1)   AS dias_retraso_promedio_si_tarde
    FROM clean.orders_summary
    WHERE valid_delivery AND in_analysis_period
    GROUP BY customer_state
)
SELECT
    RANK() OVER (ORDER BY pct_a_tiempo ASC) AS ranking_peor,
    *
FROM por_estado
ORDER BY ranking_peor;
