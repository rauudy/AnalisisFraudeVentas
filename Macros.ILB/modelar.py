import pandas as pd
import json
import os
import numpy as np

# --- 1. SOLUCIÓN AL ERROR INT64 ---
# Esta clase convierte automáticamente los tipos raros de Pandas/Numpy
# a tipos normales de Python que el JSON sí entiende.
class NumpyEncoder(json.JSONEncoder):
    def default(self, obj):
        if isinstance(obj, np.integer):
            return int(obj)
        if isinstance(obj, np.floating):
            return float(obj)
        if isinstance(obj, np.ndarray):
            return obj.tolist()
        return super(NumpyEncoder, self).default(obj)

# --- 2. CONFIGURACIÓN DE RUTAS RELATIVAS ---
# Detectamos dónde está este script (dentro de Macros.ILB)
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
# Subimos un nivel para llegar a la raiz del proyecto (AnalisisGIT)
PROJECT_ROOT = os.path.abspath(os.path.join(BASE_DIR, '..'))

# Definimos las rutas basadas en tu estructura TREE
INPUT_DIR = os.path.join(PROJECT_ROOT, 'Exportaciones.ILB')
OUTPUT_JSON = os.path.join(PROJECT_ROOT, 'web', 'db.json')

# Archivo de configuración (asumimos que está junto al script en Macros.ILB)
CONFIG_FILE = os.path.join(BASE_DIR, 'config.txt')

def leer_csv_idea(nombre_archivo):
    path = os.path.join(INPUT_DIR, f"{nombre_archivo}.CSV")
    if os.path.exists(path):
        try:
            # IDEA exporta con ; y encoding latin-1 usualmente
            return pd.read_csv(path, sep=';', decimal='.', encoding='latin-1')
        except Exception as e:
            print(f"⚠️ Error leyendo {nombre_archivo}: {e}")
            return pd.DataFrame()
    else:
        print(f"⚠️ Advertencia: No se encontró {path}")
        return pd.DataFrame()

def ejecutar_modelado():
    print(f"--- Iniciando ETL Python desde: {BASE_DIR} ---")
    
    # Leer CSVs desde Exportaciones.ILB
    df_limite = leer_csv_idea("Resumen Clientes x Limite")
    df_ratios = leer_csv_idea("Ratios maximos limite")
    df_mes = leer_csv_idea("Resumen transacciones x mes")
    df_tipo = leer_csv_idea("Resumen x transacciones por tipo de cliente")
    df_duplicados = leer_csv_idea("Transaccion Duplicadas")
    df_sospechosos = leer_csv_idea("Resumen Clientes con transacciones sospechosas")

    # Calcular KPIs (Asegurando que sean valores simples, aunque el Encoder ayuda)
    total_analizado = df_mes['MONTO_SUMA'].sum() if not df_mes.empty else 0
    
    total_sospechoso = 0
    if not df_sospechosos.empty and 'NUM_DE_REGS' in df_sospechosos.columns and 'MONTO_PROMEDIO' in df_sospechosos.columns:
         total_sospechoso = (df_sospechosos['NUM_DE_REGS'] * df_sospechosos['MONTO_PROMEDIO']).sum()
    
    num_duplicados = len(df_duplicados)
    num_tx_analizadas = int(df_mes['NUM_DE_REGS'].sum()) if not df_mes.empty else 0

    # Estructurar Data
    database = {
        "meta": {
            "proyecto": "Auditoria IDEA",
            "ruta_origen": INPUT_DIR
        },
        "kpis": {
            "total_transaccionado": total_analizado,
            "monto_riesgo": total_sospechoso,
            "transacciones_analizadas": num_tx_analizadas,
            "alertas_duplicados": num_duplicados
        },
        "graficas": {
            "tendencia_mensual": {
                "labels": df_mes['MES'].astype(str).tolist() if not df_mes.empty else [],
                "data": df_mes['MONTO_SUMA'].tolist() if not df_mes.empty else []
            },
            "distribucion_tipo": {
                "labels": df_tipo['TIPO_CLIENTE'].tolist() if not df_tipo.empty else [],
                "data": df_tipo['MONTO_SUMA'].tolist() if not df_tipo.empty else []
            },
            "top_limites": {
                "labels": df_limite.head(10)['NOMBRE'].tolist() if not df_limite.empty else [],
                "data_uso": df_limite.head(10)['MONTO_MÁX'].tolist() if not df_limite.empty else [],
                "data_limite": df_limite.head(10)['LIMITE_CREDITO_MÁX'].tolist() if not df_limite.empty else []
            }
        },
        "tablas": {
            "top_ratios": df_ratios.head(10).to_dict(orient='records') if not df_ratios.empty else [],
            "sospechosos": df_sospechosos.to_dict(orient='records') if not df_sospechosos.empty else []
        }
    }

    # Guardar JSON usando el NumpyEncoder
    # Aseguramos que la carpeta web exista
    os.makedirs(os.path.dirname(OUTPUT_JSON), exist_ok=True)
    
    with open(OUTPUT_JSON, 'w', encoding='utf-8') as f:
        # Aquí usamos cls=NumpyEncoder para evitar el error int64
        json.dump(database, f, indent=4, ensure_ascii=False, cls=NumpyEncoder)
    
    print(f"✅ Éxito: JSON generado en: {OUTPUT_JSON}")

if __name__ == "__main__":
    ejecutar_modelado()