-- =============================================================
-- 07 · Segmentación RFM de clientes
-- Pregunta  ¿Cómo se agrupan los clientes según qué tan recientemente
--           compraron (R), cuántas veces (F) y cuánto gastaron (M)?
-- Técnica   varias CTEs, NTILE(5), CASE
-- Notas
--   - Fecha de referencia 2018-09-01 (el día después del periodo).
--   - R y M se puntúan de 1 a 5 con NTILE(5) (5 = mejor).
--   - F no se puntúa con NTILE porque casi todos tienen 1 pedido;
--     se usa directo (1 pedido o 2 o más).
-- =============================================================
WITH base AS (
    SELECT customer_unique_id,
           DATE '2018-09-01' - MAX(purchase_date)  AS recencia_dias,
           COUNT(*)                                AS frecuencia,
           SUM(items_value)                        AS monto
    FROM clean.orders_summary
    WHERE is_delivered AND in_analysis_period
    GROUP BY customer_unique_id
),
puntajes AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recencia_dias DESC) AS r,   -- más reciente = 5
           NTILE(5) OVER (ORDER BY monto ASC)          AS m    -- más gasto = 5
    FROM base
),
segmentos AS (
    SELECT *,
           CASE
               WHEN frecuencia >= 2 AND r >= 4          THEN '1. Campeones'
               WHEN frecuencia >= 2                     THEN '2. Leales'
               WHEN r >= 4 AND m >= 4                   THEN '3. Nuevos de alto valor'
               WHEN r >= 4                              THEN '4. Nuevos'
               WHEN r <= 2 AND m >= 4                   THEN '5. Alto valor en riesgo'
               WHEN r <= 2                              THEN '6. Perdidos'
               ELSE                                          '7. Ocasionales'
           END AS segmento
    FROM puntajes
)
SELECT
    segmento,
    COUNT(*)                                              AS clientes,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)    AS pct_clientes,
    SUM(monto)                                            AS ventas,
    ROUND(100.0 * SUM(monto) / SUM(SUM(monto)) OVER (), 2) AS pct_ventas,
    ROUND(AVG(recencia_dias), 0)                          AS recencia_promedio_dias,
    ROUND(AVG(frecuencia), 2)                             AS pedidos_promedio,
    ROUND(AVG(monto), 2)                                  AS gasto_promedio
FROM segmentos
GROUP BY segmento
ORDER BY segmento;
