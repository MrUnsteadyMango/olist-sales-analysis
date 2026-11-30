-- =============================================================
-- 02 · Ventas mensuales
-- Pregunta  ¿Cómo evolucionan las ventas, los pedidos y los clientes mes a mes?
-- Técnica   DATE_TRUNC, GROUP BY
-- =============================================================
SELECT
    DATE_TRUNC('month', purchase_date)::date  AS mes,
    COUNT(*)                                  AS pedidos,
    COUNT(DISTINCT customer_unique_id)        AS clientes,
    SUM(items_value)                          AS ventas,
    ROUND(SUM(items_value) / COUNT(*), 2)     AS ticket_promedio
FROM clean.orders_summary
WHERE is_delivered AND in_analysis_period
GROUP BY 1
ORDER BY 1;
