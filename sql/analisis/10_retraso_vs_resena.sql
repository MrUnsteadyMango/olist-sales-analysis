-- =============================================================
-- 10 · Retraso de entrega vs nota de la reseña
-- Pregunta  ¿Los retrasos bajan la satisfacción del cliente? ¿Cuánto?
-- Técnica   CASE para crear grupos, JOIN con reseñas, comparación de promedios
-- =============================================================
WITH pedidos AS (
    SELECT o.order_id,
           o.delay_days,
           r.score,
           CASE
               WHEN o.delay_days <= 0  THEN '1. A tiempo o antes'
               WHEN o.delay_days <= 3  THEN '2. 1 a 3 días tarde'
               WHEN o.delay_days <= 7  THEN '3. 4 a 7 días tarde'
               WHEN o.delay_days <= 14 THEN '4. 8 a 14 días tarde'
               ELSE                         '5. Más de 14 días tarde'
           END AS grupo_retraso
    FROM clean.orders o
    JOIN clean.order_reviews r ON r.order_id = o.order_id
    WHERE o.valid_delivery AND o.in_analysis_period
)
SELECT
    grupo_retraso,
    COUNT(*)                                                   AS pedidos,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)         AS pct_pedidos,
    ROUND(AVG(score), 2)                                       AS nota_promedio,
    ROUND(100.0 * AVG((score <= 2)::int), 2)                   AS pct_notas_1_2,
    ROUND(100.0 * AVG((score = 5)::int), 2)                    AS pct_notas_5
FROM pedidos
GROUP BY grupo_retraso
ORDER BY grupo_retraso;
