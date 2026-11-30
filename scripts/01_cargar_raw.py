"""
01_cargar_raw.py
Carga los 9 CSV de Olist (carpeta data/raw/) al esquema "raw" de PostgreSQL.

Uso (desde la carpeta raíz del proyecto, con el entorno virtual activado):
    python scripts/01_cargar_raw.py

Requisitos:
    - Archivo .env con las credenciales (copia .env.example y complétalo)
    - PostgreSQL instalado (la base "olist" y los esquemas se crean solos)
"""

import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

RAIZ = Path(__file__).resolve().parent.parent
CARPETA_CSV = RAIZ / "data" / "raw"

load_dotenv(RAIZ / ".env")


def nombre_tabla(archivo: Path) -> str:
    """olist_order_items_dataset.csv -> order_items"""
    nombre = archivo.stem
    nombre = nombre.removeprefix("olist_").removesuffix("_dataset")
    return nombre


def url_bd(nombre_bd: str) -> str:
    return (
        f"postgresql+psycopg2://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
        f"@{os.getenv('DB_HOST', 'localhost')}:{os.getenv('DB_PORT', '5432')}"
        f"/{nombre_bd}"
    )


def preparar_base(nombre_bd: str) -> None:
    """Crea la base de datos y los esquemas raw, clean y dw si no existen."""
    admin = create_engine(url_bd("postgres"), isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        existe = conn.execute(
            text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": nombre_bd}
        ).scalar()
        if not existe:
            conn.execute(text(f'CREATE DATABASE "{nombre_bd}"'))
            print(f"Base de datos '{nombre_bd}' creada.")
        else:
            print(f"Base de datos '{nombre_bd}' ya existía.")
    admin.dispose()

    engine = create_engine(url_bd(nombre_bd))
    with engine.begin() as conn:
        for esquema in ("raw", "clean", "dw"):
            conn.execute(text(f"CREATE SCHEMA IF NOT EXISTS {esquema}"))
    print("Esquemas raw, clean y dw listos.\n")
    engine.dispose()


def main() -> None:
    nombre_bd = os.getenv("DB_NAME", "olist")
    preparar_base(nombre_bd)
    engine = create_engine(url_bd(nombre_bd))

    archivos = sorted(CARPETA_CSV.glob("*.csv"))
    if not archivos:
        raise SystemExit(f"No encontré CSV en {CARPETA_CSV}. ¿Descomprimiste el zip ahí?")

    print(f"Cargando {len(archivos)} archivos al esquema raw...\n")
    resumen = []

    for archivo in archivos:
        tabla = nombre_tabla(archivo)
        # utf-8-sig quita el BOM que traen algunos CSV en la primera columna
        df = pd.read_csv(archivo, encoding="utf-8-sig")
        df.to_sql(
            tabla,
            engine,
            schema="raw",
            if_exists="replace",  # si vuelves a correr el script, reemplaza la tabla
            index=False,
            chunksize=10_000,
            method="multi",
        )
        resumen.append((tabla, len(df), df.shape[1]))
        print(f"  ✔ raw.{tabla:<35} {len(df):>9,} filas  {df.shape[1]:>3} columnas")

    # Verificación: contar filas en la base y comparar con los CSV
    print("\nVerificando conteos en PostgreSQL...")
    with engine.connect() as conn:
        for tabla, filas_csv, _ in resumen:
            filas_db = conn.execute(text(f'SELECT COUNT(*) FROM raw."{tabla}"')).scalar()
            estado = "OK" if filas_db == filas_csv else "DIFERENTE ⚠"
            print(f"  raw.{tabla:<35} CSV={filas_csv:>9,}  BD={filas_db:>9,}  {estado}")

    print("\nListo. Siguiente paso: explorar los datos.")


if __name__ == "__main__":
    main()
