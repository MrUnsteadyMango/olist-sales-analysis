# Hallazgos del análisis

Periodo: enero 2017 – agosto 2018 · Solo pedidos entregados · Ventas = precio de los ítems, sin flete.
Los números entre paréntesis indican la consulta de `sql/analisis/` que los respalda.

## Calidad de datos

- Unir pagos con ítems sin agregar por pedido infla los ingresos en un **26.9%** (R$ 16.0 M → R$ 20.3 M). Se agregó cada tabla a nivel de pedido antes de unirlas.
- Solo 20 de 26 meses tienen datos completos; se excluyeron 2016 y septiembre–octubre 2018 para no mostrar caídas falsas.
- Se corrigieron 13 problemas de calidad: fechas como texto, códigos postales sin ceros, reseñas duplicadas, categorías sin traducción, entre otros.

## Comercial

1. **Ventas totales (01):** R$ 13.18 M en 96,211 pedidos de 93,104 clientes. Ticket promedio de R$ 137 y 1.14 ítems por pedido. El flete suma R$ 2.19 M aparte (16.6% sobre las ventas).
2. **Crecimiento (02, 03):** enero–agosto 2018 vendió 141% más que enero–agosto 2017, pero desde junio 2018 las ventas mensuales bajan un 12% frente a marzo–mayo: el crecimiento se frenó.
3. **Black Friday (03):** noviembre 2017 subió **52.4%** frente a octubre y sigue siendo el mejor mes de la serie; diciembre cayó 26.5%.
4. **Categorías (04):** de 74 categorías, las 3 primeras (*health_beauty*, *watches_gifts*, *bed_bath_table*) suman 25.9% de las ventas y las 15 primeras, 76.3%. *watches_gifts* tiene un ticket de R$ 212, casi el doble que *bed_bath_table* (R$ 110), que lidera en número de pedidos.
5. **Regiones (05):** SP, RJ y MG concentran el **63.4%** de las ventas; con 7 estados se llega al 81.5%. SP tiene el ticket más bajo del top 15 (R$ 125), mientras que estados lejanos como PA, MT y CE superan los R$ 170.

## Clientes

6. **Pareto (06):** el 10% de clientes que más gasta genera el **41.1%** de las ventas, pero llegar al 80% requiere cerca de la mitad de los clientes. No se cumple el 80/20: las ventas dependen de muchos clientes de una sola compra.
7. **Segmentos RFM (07):** solo el 3.0% de clientes compró más de una vez (Campeones + Leales). Los segmentos de **alto valor y una sola compra** (Nuevos de alto valor + Alto valor en riesgo) son el 30.2% de los clientes y generan el **57.9%** de las ventas.
8. **Recompra (01, 08):** solo 2,789 clientes (3.0%) volvieron a comprar. En ninguna cohorte la recompra al mes siguiente supera el 0.72%. Olist prácticamente no retiene clientes. (Las cohortes de 2018 muestran ceros al final porque aún no pasó el tiempo, no porque nadie volviera.)

## Operaciones

9. **Entregas por estado (09):** a nivel nacional, el 93.2% llega a tiempo en 12.5 días promedio. Los peores estados están en el noreste: Alagoas (AL) entrega a tiempo solo el 78.5% en 24.5 días. RJ, el 2.º mercado, tiene 87.9% a tiempo y **1,495 pedidos tardíos**, el mayor volumen entre los estados con peor desempeño.
10. **Retraso vs reseña (10):** los pedidos a tiempo tienen nota 4.29. Con solo **1 a 3 días de retraso, la nota cae a 3.29** (−1 punto), y con 4 a 7 días baja a 2.10. Las notas de 1–2 estrellas pasan del 9.3% (a tiempo) al 67.7% (4–7 días tarde): 7.3 veces más.

## Recomendaciones

- **Reactivar a los clientes de "Alto valor en riesgo"** (13,715 clientes, 28.8% de las ventas) con una campaña dirigida: compraron mucho, pero hace más de un año.
- **Incentivar la segunda compra** de los "Nuevos de alto valor" (cupón post-entrega o programa de puntos): con una recompra del 3%, cada punto adicional de retención tiene gran impacto.
- **Priorizar la logística del noreste y de RJ**, y fijar fechas estimadas más realistas: incluso 1 a 3 días de retraso cuestan un punto de satisfacción.
- **Planificar capacidad para Black Friday**, el pico de ventas del año.
