from flask import Flask, request, jsonify
from flask_cors import CORS
import joblib
import pandas as pd
import numpy as np
import psycopg2
from psycopg2.extras import RealDictCursor
import json

app = Flask(__name__)
CORS(app)

# 1. Cargar "Cerebros"
try:
    model = joblib.load('modelo_final.pkl')
    encoders = joblib.load('codificadores.pkl')
    # Extraer el orden exacto de las columnas (excepto el diagnóstico)
    # Esto es vital para que la IA no se confunda
    expected_columns = encoders['feature_names'] 
    print("✅ Modelo y encoders cargados correctamente.")
except Exception as e:
    print(f"❌ Error cargando archivos: {e}. ¿Ejecutaste train_model.py?")

# 2. Configuración DB
db_config = {"host": "localhost", "port": 5435, "database": "vitamin_exam", "user": "admin", "password": "admin"}

@app.route('/predict', methods=['POST'])
def predict():
    try:
        data = request.json
        print(f"📥 Recibido: {data}")
        
        # Crear DataFrame y rellenar lo que falte con valores por defecto
        df_input = pd.DataFrame([data])
        
        # Asegurar que todas las columnas existan (si no vienen, poner 0 o el promedio)
        for col in expected_columns:
            if col not in df_input.columns:
                df_input[col] = 0

        # Ordenar columnas exactamente como en el entrenamiento
        df_input = df_input[expected_columns]

        # Aplicar Encoders a las variables categóricas
        for col, le in encoders.items():
            if col in df_input.columns and col != 'disease_diagnosis' and col != 'feature_names':
                val = str(df_input[col].iloc[0])
                # Si el valor no existe en el encoder, usamos el primero por defecto
                df_input[col] = le.transform([val])[0] if val in le.classes_ else le.transform([le.classes_[0]])[0]

        # Predicción
        pred_numeric = model.predict(df_input)[0]
        classes = encoders['disease_diagnosis'].classes_
        pred_idx = int(np.clip(round(pred_numeric), 0, len(classes) - 1))
        prediction_text = classes[pred_idx]

        # Guardar en Postgres
        conn = psycopg2.connect(**db_config)
        cur = conn.cursor()
        cur.execute("INSERT INTO predictions (input_data, prediction) VALUES (%s, %s)",
                    (json.dumps(data), prediction_text))
        conn.commit()
        cur.close()
        conn.close()

        print(f"📤 Predicción: {prediction_text}")
        return jsonify({"prediction": prediction_text})
    except Exception as e:
        print(f"❌ ERROR: {str(e)}")
        return jsonify({"error": str(e)}), 500

@app.route('/history', methods=['GET'])
def history():
    try:
        conn = psycopg2.connect(**db_config)
        cur = conn.cursor(cursor_factory=RealDictCursor)
        cur.execute("SELECT prediction, created_at FROM predictions ORDER BY created_at DESC LIMIT 10")
        rows = cur.fetchall()
        cur.close()
        conn.close()
        return jsonify(rows)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)