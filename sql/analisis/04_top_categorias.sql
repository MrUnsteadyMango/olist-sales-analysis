-- =============================================================
-- 04 · Ranking de categorías
-- Pregunta  ¿Qué categorías venden más, cuánto pesan del total y
--           cuántas hacen falta para llegar al 80% de las ventas?
-- Técnica   RANK(), SUM() OVER () para el total,
--           SUM() OVER (ORDER BY ...) para el acumulado
-- =============================================================
WITH por_categoria AS (
    SELECT p.category_en               AS categoria,
           COUNT(DISTINCT i.order_id)  AS pedidos,
           SUM(i.price)                AS ventas
    FROM clean.order_items i
    JOIN clean.orders   o ON o.order_id   = i.order_id
    JOIN clean.products p ON p.product_id = i.product_id
    WHERE o.is_delivered AND o.in_analysis_period
    GROUP BY p.category_en
)
SELECT
    RANK() OVER (ORDER BY ventas DESC)                               AS ranking,
    categoria,
    pedidos,
    ventas,
    ROUND(ventas / pedidos, 2)                                       AS ticket_promedio,
    ROUND(100.0 * ventas / SUM(ventas) OVER (), 2)                   AS pct_ventas,
    ROUND(100.0 * SUM(ventas) OVER (ORDER BY ventas DESC)
                / SUM(ventas) OVER (), 2)                            AS pct_acumulado
FROM por_categoria
ORDER BY ranking;
