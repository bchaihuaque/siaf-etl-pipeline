import os
import pandas as pd
from sqlalchemy import create_engine, text, event 
from sqlalchemy.types import NVARCHAR, String, Numeric, Integer
import urllib
from datetime import datetime
import gc # Garbage collector para liberar RAM
import socket

# ------- CONFIGURACIÓN DE USUARIO ------------
HOSTNAME = socket.gethostname()
SERVER = 'CPU-6974'
DATABASE = 'SIAF_DB'
TABLE_NAME = 'GASTOS_SIAF'
DRIVER = 'ODBC Driver 17 for SQL Server'

# Directorio de datos (RAW DATA)
if HOSTNAME == 'CPU-6974': #PC MEF
    DATA_DIR = r'D:\OneDrive bchaihuaque\OneDrive - MINISTERIO DE ECONOMIA Y FINANZAS\Data\historico'
elif HOSTNAME == 'bchaihuaque-Latitude-E7450':
    DATA_DIR = r'/home/bchaihuaque/onedrive_MEF_local/Data/SIAF-public-spending-pipeline'
else: 
    DATA_DIR = 'D:\data'

# Archivos a procesar
FILES_MAP = {
    2021: "2021-Gasto.csv",
    2022: "2022-Gasto.csv",
    2023: "2023-Gasto.csv",
    2024: "2024-Gasto-Mensual.csv",
    2025: "2025-Gasto-Mensual.csv"
}

def get_engine():
    params = urllib.parse.quote_plus(f'DRIVER={DRIVER};SERVER={SERVER};DATABASE={DATABASE};Trusted_Connection=yes;')
    return create_engine(f"mssql+pyodbc:///?odbc_connect={params}", fast_executemany=True)

def detect_separator(filepath):
    """Detecta ; o , leyendo la primera linea"""
    with open(filepath, 'r', encoding='latin-1') as f:
        line = f.readline()
    if ';' in line and line.count(';') > line.count(','):
        return ';'
    return ','

def load_data():
    engine = get_engine()
    print("Iniciando Carga Masiva Sin Límites...")

    for year, filename in FILES_MAP.items():
        path = os.path.join(DATA_DIR, filename)
        if not os.path.exists(path):
            print(f"Saltando {filename} (No existe)")
            continue
            
        print(f"[{datetime.now()}] Procesando {year} ({filename})...")
        sep = detect_separator(path)
        print(f"   -> Separador: '{sep}'")

        if year == 2025:
             with engine.connect() as conn:
                conn.execute(text(f"DELETE FROM {TABLE_NAME} WHERE ANO_EJE = {year}"))
                conn.commit()

        try:
            # 1. Leer solo las cabeceras para construir el MAPA DE TIPOS
            # Esto es lo que soluciona el error "Truncation"
            preview = pd.read_csv(path, nrows=1, sep=sep, encoding='latin-1')
            preview.columns = [c.strip().upper() for c in preview.columns]
            
            dtype_mapping = {}
            for col in preview.columns:
                if 'MONTO' in col:
                    dtype_mapping[col] = Numeric(20, 2)
                elif 'ANO_EJE' in col or 'MES_EJE' in col:
                    dtype_mapping[col] = Integer()
                else:
                    # AQUÍ ESTÁ LA MAGIA: Forzamos NVARCHAR(MAX) usando None como longitud
                    dtype_mapping[col] = NVARCHAR(None) 

            # 2. Carga real por chunks
            chunk_iterator = pd.read_csv(
                path, 
                chunksize=50000, 
                encoding='latin-1', 
                sep=sep, 
                low_memory=False, 
                dtype=str, # Leemos todo como texto crudo primero
                on_bad_lines='skip',
                quotechar='"'
            )
            
            rows = 0
            for chunk in chunk_iterator:
                chunk.columns = [c.strip().upper() for c in chunk.columns]
                chunk['ANO_EJE'] = year
                
                # Convertir montos
                for col in chunk.columns:
                    if 'MONTO' in col:
                        chunk[col] = chunk[col].str.replace(',', '', regex=False)
                        chunk[col] = pd.to_numeric(chunk[col], errors='coerce').fillna(0)

                # Insertar usando el dtype_mapping que permite textos gigantes
                chunk.to_sql(
                    TABLE_NAME, 
                    engine, 
                    if_exists='append', 
                    index=False, 
                    schema='dbo',
                    dtype=dtype_mapping  # <--- ESTO EVITA EL ERROR
                )
                
                rows += len(chunk)
                print(f"   -> {rows:,.0f} filas insertadas...", end='\r')
                del chunk
                gc.collect()
            
            print(f"\n   -> Fin correcto del año {year}.\n")

        except Exception as e:
            print(f"\n   [ERROR FATAL] {e}")

if __name__ == "__main__":
    load_data()