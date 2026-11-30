-- =============================================================
-- 06 · Pareto de clientes (por deciles)
-- Pregunta  ¿Qué parte de las ventas viene del 10%, 20%... de mejores clientes?
--           ¿Se cumple la regla 80/20?
-- Técnica   NTILE(10) divide a los clientes en 10 grupos iguales,
--           ordenados de mayor a menor gasto; luego acumulado con SUM() OVER
-- Cómo leerlo  el decil 1 es el 10% de clientes que más gasta.
--           Mira en qué decil "pct_ventas_acumulado" pasa de 80.
-- =============================================================
WITH gasto AS (
    SELECT customer_unique_id,
           SUM(items_value) AS ventas
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
    GROUP BY customer_unique_id
),
deciles AS (
    SELECT ventas,
           NTILE(10) OVER (ORDER BY ventas DESC) AS decil
    FROM gasto
),
resumen AS (
    SELECT decil,
           COUNT(*)            AS clientes,
           SUM(ventas)         AS ventas,
           MIN(ventas)         AS gasto_minimo,
           MAX(ventas)         AS gasto_maximo
    FROM deciles
    GROUP BY decil
)
SELECT
    decil,
    decil * 10                                                   AS pct_clientes_acumulado,
    clientes,
    ventas,
    gasto_minimo,
    gasto_maximo,
    ROUND(100.0 * ventas / SUM(ventas) OVER (), 2)               AS pct_ventas,
    ROUND(100.0 * SUM(ventas) OVER (ORDER BY decil)
                / SUM(ventas) OVER (), 2)                        AS pct_ventas_acumulado
FROM resumen
ORDER BY decil;
