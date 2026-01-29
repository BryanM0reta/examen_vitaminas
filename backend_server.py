from flask import Flask, request, jsonify
from flask_cors import CORS
import joblib
import pandas as pd
import numpy as np
import psycopg2
from psycopg2.extras import RealDictCursor

app = Flask(__name__)
CORS(app)

# Cargar Modelo y Encoders
model = joblib.load('modelo_final.pkl')
encoders = joblib.load('codificadores.pkl')

# Configuración DB
db_config = {
    "host": "localhost",
    "port": 5435,
    "database": "vitamin_exam",
    "user": "admin",
    "password": "admin"
}

def get_db_connection():
    return psycopg2.connect(**db_config)

# Crear tabla si no existe
conn = get_db_connection()
cur = conn.cursor()
cur.execute('''
    CREATE TABLE IF NOT EXISTS predictions (
        id SERIAL PRIMARY KEY,
        input_data JSONB,
        prediction TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
''')
conn.commit()
cur.close()
conn.close()

@app.route('/predict', methods=['POST'])
def predict():
    try:
        data = request.json
        df_input = pd.DataFrame([data])
        
        # Preprocesar entrada usando los encoders guardados
        for col, le in encoders.items():
            if col in df_input.columns and col != 'disease_diagnosis':
                # Manejar valores nuevos no vistos en el entrenamiento
                df_input[col] = df_input[col].map(lambda s: le.transform([s])[0] if s in le.classes_ else -1)
        
        # Asegurar que todas las columnas de entrenamiento estén presentes
        # (Excluyendo el target y symptoms_list)
        # Aquí simplificamos asumiendo que el JSON trae todo
        
        # Realizar predicción
        pred_numeric = model.predict(df_input)[0]
        # Redondear al entero más cercano y asegurar límites
        pred_idx = int(np.clip(round(pred_numeric), 0, len(encoders['disease_diagnosis'].classes_) - 1))
        prediction_text = encoders['disease_diagnosis'].classes_[pred_idx]
        
        # Guardar en DB
        conn = get_db_connection()
        cur = conn.cursor()
        import json
        cur.execute("INSERT INTO predictions (input_data, prediction) VALUES (%s, %s)",
                    (json.dumps(data), prediction_text))
        conn.commit()
        cur.close()
        conn.close()
        
        return jsonify({"prediction": prediction_text})
    except Exception as e:
        return jsonify({"error": str(e)}), 400

@app.route('/history', methods=['GET'])
def history():
    conn = get_db_connection()
    cur = conn.cursor(cursor_factory=RealDictCursor)
    cur.execute("SELECT * FROM predictions ORDER BY created_at DESC LIMIT 10")
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return jsonify(rows)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
