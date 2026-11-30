-- =============================================================
-- 01_crear_clean.sql
-- Crea el esquema "clean" a partir de "raw", aplicando las 13
-- correcciones encontradas en notebooks/01_exploracion.ipynb.
--
-- Se ejecuta con:  python scripts/02_crear_clean.py
-- (el script lo corre todo en una sola transacción: si algo falla,
--  no se guarda nada a medias).
--
-- Es seguro ejecutarlo varias veces: borra y recrea "clean".
-- =============================================================

DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;


-- -------------------------------------------------------------
-- 1. CLIENTES
-- Problema 2: códigos postales sin ceros iniciales -> texto de 5 dígitos
-- -------------------------------------------------------------
CREATE TABLE clean.customers AS
SELECT customer_id,
       customer_unique_id,
       LPAD(customer_zip_code_prefix::text, 5, '0') AS zip_code,
       customer_city                                AS city,
       customer_state                               AS state
FROM raw.customers;

ALTER TABLE clean.customers ADD PRIMARY KEY (customer_id);
CREATE INDEX ON clean.customers (customer_unique_id);


-- -------------------------------------------------------------
-- 2. VENDEDORES
-- Problema 2: códigos postales
-- -------------------------------------------------------------
CREATE TABLE clean.sellers AS
SELECT seller_id,
       LPAD(seller_zip_code_prefix::text, 5, '0') AS zip_code,
       seller_city                                AS city,
       seller_state                               AS state
FROM raw.sellers;

ALTER TABLE clean.sellers ADD PRIMARY KEY (seller_id);


-- -------------------------------------------------------------
-- 3. GEOLOCALIZACIÓN
-- Problema 12: ~53 filas por código postal -> una fila por código
--              (promedio de latitud y longitud; la ciudad más frecuente)
-- Problema 2:  códigos postales
-- -------------------------------------------------------------
CREATE TABLE clean.geolocation AS
SELECT LPAD(geolocation_zip_code_prefix::text, 5, '0')          AS zip_code,
       AVG(geolocation_lat)                                     AS lat,
       AVG(geolocation_lng)                                     AS lng,
       MODE() WITHIN GROUP (ORDER BY geolocation_city)          AS city,
       MODE() WITHIN GROUP (ORDER BY geolocation_state)         AS state
FROM raw.geolocation
GROUP BY 1;

ALTER TABLE clean.geolocation ADD PRIMARY KEY (zip_code);


-- -------------------------------------------------------------
-- 4. TRADUCCIÓN DE CATEGORÍAS
-- Problema 9: 2 categorías sin traducción -> se agregan a mano
-- -------------------------------------------------------------
CREATE TABLE clean.category_translation AS
SELECT product_category_name         AS category_pt,
       product_category_name_english AS category_en
FROM raw.product_category_name_translation
UNION ALL
SELECT 'portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_food_preparers'
UNION ALL
SELECT 'pc_gamer', 'pc_gamer';

ALTER TABLE clean.category_translation ADD PRIMARY KEY (category_pt);


-- -------------------------------------------------------------
-- 5. PRODUCTOS
-- Problema 8:  610 sin categoría -> 'sin_categoria'
-- Problema 10: "lenght" -> "length" y medidas como enteros
-- -------------------------------------------------------------
CREATE TABLE clean.products AS
SELECT p.product_id,
       COALESCE(p.product_category_name, 'sin_categoria') AS category_pt,
       COALESCE(t.category_en, 'sin_categoria')           AS category_en,
       p.product_name_lenght::int                         AS name_length,
       p.product_description_lenght::int                  AS description_length,
       p.product_photos_qty::int                          AS photos_qty,
       p.product_weight_g::int                            AS weight_g,
       p.product_length_cm::int                           AS length_cm,
       p.product_height_cm::int                           AS height_cm,
       p.product_width_cm::int                            AS width_cm
FROM raw.products p
LEFT JOIN clean.category_translation t
       ON t.category_pt = p.product_category_name;

ALTER TABLE clean.products ADD PRIMARY KEY (product_id);


-- -------------------------------------------------------------
-- 6. PEDIDOS
-- Problema 1: fechas de texto -> timestamp / date
-- Problema 3: marca de periodo de análisis (ene 2017 - ago 2018)
-- Problema 4: marca de pedido entregado
-- Problema 5: los 8 entregados sin fecha no cuentan para tiempos
-- Se agregan columnas calculadas que se usarán en el análisis.
-- -------------------------------------------------------------
CREATE TABLE clean.orders AS
WITH base AS (
    SELECT order_id,
           customer_id,
           order_status                                   AS status,
           order_purchase_timestamp::timestamp            AS purchase_ts,
           order_approved_at::timestamp                   AS approved_ts,
           order_delivered_carrier_date::timestamp        AS delivered_carrier_ts,
           order_delivered_customer_date::timestamp       AS delivered_customer_ts,
           order_estimated_delivery_date::timestamp::date AS estimated_delivery_date
    FROM raw.orders
)
SELECT b.*,
       b.purchase_ts::date AS purchase_date,
       (b.purchase_ts >= DATE '2017-01-01'
        AND b.purchase_ts <  DATE '2018-09-01')           AS in_analysis_period,
       (b.status = 'delivered')                           AS is_delivered,
       (b.status = 'delivered'
        AND b.delivered_customer_ts IS NOT NULL)          AS valid_delivery,
       CASE WHEN b.status = 'delivered' AND b.delivered_customer_ts IS NOT NULL
            THEN ROUND(EXTRACT(EPOCH FROM b.delivered_customer_ts - b.purchase_ts) / 86400.0, 1)
       END                                                AS delivery_days,
       CASE WHEN b.status = 'delivered' AND b.delivered_customer_ts IS NOT NULL
            THEN b.delivered_customer_ts::date - b.estimated_delivery_date
       END                                                AS delay_days,   -- positivo = llegó tarde
       CASE WHEN b.status = 'delivered' AND b.delivered_customer_ts IS NOT NULL
            THEN b.delivered_customer_ts::date <= b.estimated_delivery_date
       END                                                AS on_time
FROM base b;

ALTER TABLE clean.orders ADD PRIMARY KEY (order_id);
ALTER TABLE clean.orders
    ADD FOREIGN KEY (customer_id) REFERENCES clean.customers (customer_id);
CREATE INDEX ON clean.orders (purchase_date);


-- -------------------------------------------------------------
-- 7. ÍTEMS DE PEDIDO
-- Problema 1:  fecha límite de envío -> timestamp
-- Problema 11: montos -> numeric(10,2)
-- -------------------------------------------------------------
CREATE TABLE clean.order_items AS
SELECT order_id,
       order_item_id,
       product_id,
       seller_id,
       shipping_limit_date::timestamp  AS shipping_limit_ts,
       price::numeric(10, 2)           AS price,
       freight_value::numeric(10, 2)   AS freight_value
FROM raw.order_items;

ALTER TABLE clean.order_items ADD PRIMARY KEY (order_id, order_item_id);
ALTER TABLE clean.order_items
    ADD FOREIGN KEY (order_id)   REFERENCES clean.orders   (order_id),
    ADD FOREIGN KEY (product_id) REFERENCES clean.products (product_id),
    ADD FOREIGN KEY (seller_id)  REFERENCES clean.sellers  (seller_id);
CREATE INDEX ON clean.order_items (product_id);
CREATE INDEX ON clean.order_items (seller_id);


-- -------------------------------------------------------------
-- 8. PAGOS
-- Problema 7:  3 pagos 'not_defined' de R$ 0 -> fuera
-- Problema 11: montos -> numeric(10,2)
-- -------------------------------------------------------------
CREATE TABLE clean.order_payments AS
SELECT order_id,
       payment_sequential,
       payment_type,
       payment_installments::int         AS installments,
       payment_value::numeric(10, 2)     AS payment_value
FROM raw.order_payments
WHERE payment_type <> 'not_defined';

ALTER TABLE clean.order_payments ADD PRIMARY KEY (order_id, payment_sequential);
ALTER TABLE clean.order_payments
    ADD FOREIGN KEY (order_id) REFERENCES clean.orders (order_id);


-- -------------------------------------------------------------
-- 9. RESEÑAS
-- Problema 13: reseñas duplicadas y pedidos con varias reseñas
--              -> se queda la más reciente de cada pedido (ROW_NUMBER)
-- Problema 1:  fechas -> timestamp / date
-- -------------------------------------------------------------
CREATE TABLE clean.order_reviews AS
WITH ordenadas AS (
    SELECT r.*,
           ROW_NUMBER() OVER (
               PARTITION BY r.order_id
               ORDER BY r.review_answer_timestamp::timestamp DESC,
                        r.review_creation_date::timestamp    DESC,
                        r.review_id
           ) AS rn
    FROM raw.order_reviews r
)
SELECT order_id,
       review_id,
       review_score::int                          AS score,
       review_comment_title                       AS comment_title,
       review_comment_message                     AS comment_message,
       (review_comment_message IS NOT NULL)       AS has_comment,
       review_creation_date::timestamp::date      AS created_date,
       review_answer_timestamp::timestamp         AS answered_ts
FROM ordenadas
WHERE rn = 1;

ALTER TABLE clean.order_reviews ADD PRIMARY KEY (order_id);
ALTER TABLE clean.order_reviews
    ADD FOREIGN KEY (order_id) REFERENCES clean.orders (order_id);


-- -------------------------------------------------------------
-- 10. VISTA DE APOYO: un pedido por fila con sus totales
-- Problema 6: ítems y pagos se agregan POR PEDIDO antes de unirlos,
--             así no se duplican montos (el error del 26.9%).
-- -------------------------------------------------------------
CREATE VIEW clean.orders_summary AS
WITH items AS (
    SELECT order_id,
           COUNT(*)           AS n_items,
           SUM(price)         AS items_value,
           SUM(freight_value) AS freight_value
    FROM clean.order_items
    GROUP BY order_id
),
pagos AS (
    SELECT order_id,
           SUM(payment_value) AS paid_value,
           MAX(installments)  AS max_installments,
           COUNT(*)           AS n_payments
    FROM clean.order_payments
    GROUP BY order_id
)
SELECT o.*,
       c.customer_unique_id,
       c.state            AS customer_state,
       i.n_items,
       i.items_value,
       i.freight_value,
       p.paid_value,
       p.max_installments,
       p.n_payments,
       r.score            AS review_score
FROM clean.orders o
JOIN clean.customers   c ON c.customer_id = o.customer_id
LEFT JOIN items        i ON i.order_id    = o.order_id
LEFT JOIN pagos        p ON p.order_id    = o.order_id
LEFT JOIN clean.order_reviews r ON r.order_id = o.order_id;
