"""
02_crear_clean.py
Ejecuta sql/01_crear_clean.sql (crea el esquema "clean") y luego
muestra consultas de control para comprobar que la limpieza salió bien.

Uso (desde la carpeta raíz del proyecto, con el entorno virtual activado):
    python scripts/02_crear_clean.py
"""

import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine

RAIZ = Path(__file__).resolve().parent.parent
load_dotenv(RAIZ / ".env")

engine = create_engine(
    f"postgresql+psycopg2://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
    f"@{os.getenv('DB_HOST', 'localhost')}:{os.getenv('DB_PORT', '5432')}"
    f"/{os.getenv('DB_NAME', 'olist')}"
)

pd.set_option("display.width", 120)
pd.set_option("display.float_format", "{:,.2f}".format)


def q(sql: str) -> pd.DataFrame:
    return pd.read_sql(sql, engine)


def titulo(texto: str) -> None:
    print("\n" + "=" * 70 + f"\n{texto}\n" + "=" * 70)


# ---------------------------------------------------------------
# 1. Ejecutar la limpieza en una sola transacción
# ---------------------------------------------------------------
sql_limpieza = (RAIZ / "sql" / "01_crear_clean.sql").read_text(encoding="utf-8")

conn = engine.raw_connection()
try:
    with conn.cursor() as cur:
        cur.execute(sql_limpieza)
    conn.commit()
    print("✔ Esquema clean creado.")
except Exception:
    conn.rollback()
    print("✘ Hubo un error. No se guardó ningún cambio. Detalle:")
    raise
finally:
    conn.close()


# ---------------------------------------------------------------
# 2. Controles
# ---------------------------------------------------------------
titulo("Filas por tabla: raw vs clean")
print(q("""
SELECT 'customers' AS tabla,
       (SELECT COUNT(*) FROM raw.customers)   AS raw,
       (SELECT COUNT(*) FROM clean.customers) AS clean
UNION ALL SELECT 'sellers',        (SELECT COUNT(*) FROM raw.sellers),        (SELECT COUNT(*) FROM clean.sellers)
UNION ALL SELECT 'geolocation',    (SELECT COUNT(*) FROM raw.geolocation),    (SELECT COUNT(*) FROM clean.geolocation)
UNION ALL SELECT 'products',       (SELECT COUNT(*) FROM raw.products),       (SELECT COUNT(*) FROM clean.products)
UNION ALL SELECT 'orders',         (SELECT COUNT(*) FROM raw.orders),         (SELECT COUNT(*) FROM clean.orders)
UNION ALL SELECT 'order_items',    (SELECT COUNT(*) FROM raw.order_items),    (SELECT COUNT(*) FROM clean.order_items)
UNION ALL SELECT 'order_payments', (SELECT COUNT(*) FROM raw.order_payments), (SELECT COUNT(*) FROM clean.order_payments)
UNION ALL SELECT 'order_reviews',  (SELECT COUNT(*) FROM raw.order_reviews),  (SELECT COUNT(*) FROM clean.order_reviews)
""").to_string(index=False))

titulo("Control de montos: la vista por pedido NO duplica pagos")
print(q("""
SELECT (SELECT ROUND(SUM(payment_value)::numeric, 2) FROM raw.order_payments) AS total_pagado_raw,
       (SELECT SUM(paid_value) FROM clean.orders_summary)                      AS total_pagado_vista
""").to_string(index=False))

titulo("Pedidos del periodo de análisis (ene 2017 - ago 2018)")
print(q("""
SELECT COUNT(*)                                   AS pedidos_en_periodo,
       COUNT(*) FILTER (WHERE is_delivered)       AS entregados,
       COUNT(*) FILTER (WHERE valid_delivery)     AS con_entrega_valida,
       ROUND(AVG(delivery_days), 1)               AS dias_entrega_promedio,
       ROUND(AVG(on_time::int) * 100, 1)          AS pct_a_tiempo
FROM clean.orders
WHERE in_analysis_period
""").to_string(index=False))

titulo("Ventas por mes (pedidos entregados, precio de ítems sin flete)")
print(q("""
SELECT DATE_TRUNC('month', purchase_date)::date AS mes,
       COUNT(*)                                  AS pedidos,
       SUM(items_value)                          AS ventas,
       ROUND(AVG(items_value), 2)                AS ticket_promedio
FROM clean.orders_summary
WHERE is_delivered AND in_analysis_period
GROUP BY 1
ORDER BY 1
""").to_string(index=False))

titulo("Top 10 categorías por ventas")
print(q("""
SELECT p.category_en          AS categoria,
       COUNT(DISTINCT i.order_id) AS pedidos,
       SUM(i.price)           AS ventas
FROM clean.order_items i
JOIN clean.orders   o ON o.order_id   = i.order_id
JOIN clean.products p ON p.product_id = i.product_id
WHERE o.is_delivered AND o.in_analysis_period
GROUP BY 1
ORDER BY ventas DESC
LIMIT 10
""").to_string(index=False))

titulo("Top 10 estados por ventas")
print(q("""
SELECT customer_state AS estado,
       COUNT(*)        AS pedidos,
       SUM(items_value) AS ventas
FROM clean.orders_summary
WHERE is_delivered AND in_analysis_period
GROUP BY 1
ORDER BY ventas DESC
LIMIT 10
""").to_string(index=False))

print("\nListo. Revisa que los números tengan sentido y guarda el avance en GitHub.")
