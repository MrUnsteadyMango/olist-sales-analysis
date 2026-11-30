"""
03_analisis.py
Ejecuta las 10 consultas de sql/analisis/, muestra un resumen de cada una
y guarda el resultado completo en la carpeta resultados/ (un CSV por consulta).

Uso (desde la carpeta raíz del proyecto, con el entorno virtual activado):
    python scripts/03_analisis.py            -> ejecuta las 10
    python scripts/03_analisis.py 07         -> ejecuta solo la que empieza con 07
"""

import os
import sys
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine

RAIZ = Path(__file__).resolve().parent.parent
CARPETA_SQL = RAIZ / "sql" / "analisis"
CARPETA_RESULTADOS = RAIZ / "resultados"
CARPETA_RESULTADOS.mkdir(exist_ok=True)

load_dotenv(RAIZ / ".env")
engine = create_engine(
    f"postgresql+psycopg2://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
    f"@{os.getenv('DB_HOST', 'localhost')}:{os.getenv('DB_PORT', '5432')}"
    f"/{os.getenv('DB_NAME', 'olist')}"
)

pd.set_option("display.width", 160)
pd.set_option("display.max_columns", 20)
pd.set_option("display.float_format", "{:,.2f}".format)


def ejecutar(sql: str) -> pd.DataFrame:
    """Ejecuta el SQL tal cual (con comentarios) y devuelve un DataFrame."""
    conn = engine.raw_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql)
            columnas = [c[0] for c in cur.description]
            filas = cur.fetchall()
        conn.commit()
    finally:
        conn.close()
    df = pd.DataFrame(filas, columns=columnas)
    # Los numeric de PostgreSQL llegan como Decimal: se pasan a número normal
    for col in df.columns:
        if df[col].dtype == object:
            convertido = pd.to_numeric(df[col], errors="coerce")
            if convertido.notna().sum() == df[col].notna().sum():
                df[col] = convertido
    return df


def pregunta(sql: str) -> str:
    """Devuelve la pregunta completa del encabezado (aunque ocupe varias líneas)."""
    partes, leyendo = [], False
    for linea in sql.splitlines():
        if linea.startswith("-- Pregunta"):
            partes.append(linea.replace("-- Pregunta", "").strip())
            leyendo = True
        elif leyendo and linea.startswith("--          "):
            partes.append(linea[2:].strip())
        elif leyendo:
            break
    return " ".join(partes)


filtro = sys.argv[1] if len(sys.argv) > 1 else ""
archivos = sorted(p for p in CARPETA_SQL.glob("*.sql") if p.name.startswith(filtro))

for archivo in archivos:
    sql = archivo.read_text(encoding="utf-8")
    df = ejecutar(sql)
    df.to_csv(CARPETA_RESULTADOS / f"{archivo.stem}.csv", index=False, encoding="utf-8-sig")

    print("\n" + "=" * 90)
    print(f"{archivo.stem}")
    print(f"¿{pregunta(sql).lstrip('¿')}")
    print("=" * 90)

    if archivo.stem.startswith("08"):
        # Retención por cohortes: se muestra como matriz (cohorte x meses después)
        matriz = df.pivot(index="cohorte", columns="meses_despues", values="pct_retencion")
        matriz = matriz[[c for c in matriz.columns if c <= 6]]
        matriz.insert(0, "clientes", df.groupby("cohorte")["clientes_cohorte"].first())
        print("% de clientes de cada cohorte que vuelve a comprar N meses después (0 a 6)")
        print(matriz.fillna(0).to_string())
        matriz.to_csv(CARPETA_RESULTADOS / "08_recompra_cohortes_matriz.csv", encoding="utf-8-sig")
    else:
        print(df.head(15).to_string(index=False))
        if len(df) > 15:
            print(f"... ({len(df)} filas en total, ver resultados/{archivo.stem}.csv)")

print(f"\nListo. Resultados guardados en {CARPETA_RESULTADOS}")
