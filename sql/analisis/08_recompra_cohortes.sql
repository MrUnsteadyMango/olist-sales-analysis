-- =============================================================
-- 08 · Retención por cohortes
-- Pregunta  De los clientes que compraron por primera vez en un mes,
--           ¿qué porcentaje vuelve a comprar 1, 2, 3... meses después?
-- Técnica   MIN() para la primera compra, AGE() para meses transcurridos,
--           COUNT(DISTINCT) por cohorte y mes
-- Cómo leerlo  cada fila es (cohorte, meses después). meses_despues = 0
--           es el mes de la primera compra (siempre 100%). El script lo
--           muestra como una tabla tipo mapa de calor.
-- =============================================================
WITH compras AS (
    SELECT customer_unique_id,
           DATE_TRUNC('month', purchase_date)::date AS mes
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
),
primera AS (
    SELECT customer_unique_id,
           MIN(mes) AS cohorte
    FROM compras
    GROUP BY customer_unique_id
),
actividad AS (
    SELECT DISTINCT
           p.cohorte,
           c.customer_unique_id,
           (EXTRACT(YEAR  FROM AGE(c.mes, p.cohorte)) * 12
          + EXTRACT(MONTH FROM AGE(c.mes, p.cohorte)))::int AS meses_despues
    FROM compras c
    JOIN primera p ON p.customer_unique_id = c.customer_unique_id
),
tamanio AS (
    SELECT cohorte, COUNT(*) AS clientes_cohorte
    FROM primera
    GROUP BY cohorte
)
SELECT
    a.cohorte,
    t.clientes_cohorte,
    a.meses_despues,
    COUNT(*)                                            AS clientes_activos,
    ROUND(100.0 * COUNT(*) / t.clientes_cohorte, 2)     AS pct_retencion
FROM actividad a
JOIN tamanio t ON t.cohorte = a.cohorte
GROUP BY a.cohorte, t.clientes_cohorte, a.meses_despues
ORDER BY a.cohorte, a.meses_despues;
