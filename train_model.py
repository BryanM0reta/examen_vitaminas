import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.linear_model import LinearRegression
from sklearn.preprocessing import LabelEncoder
import joblib

# 1. Cargar datos
df = pd.read_csv('vitamin_deficiency_disease_dataset_20260123.csv')

# 2. Preprocesamiento
# Llenar nulos en alcohol_consumption
df['alcohol_consumption'] = df['alcohol_consumption'].fillna('None')

# Identificar columnas
target_col = 'disease_diagnosis'
drop_cols = [target_col, 'symptoms_list'] # symptoms_list es redundante con los flags 'has_...'
cat_cols = ['gender', 'smoking_status', 'alcohol_consumption', 'exercise_level', 
            'diet_type', 'sun_exposure', 'income_level', 'latitude_region']

# Diccionario para guardar encoders
encoders = {}

# Codificar variables categóricas de entrada
for col in cat_cols:
    le = LabelEncoder()
    df[col] = le.fit_transform(df[col].astype(str))
    encoders[col] = le

# Codificar Target (Enfermedad)
target_le = LabelEncoder()
df[target_col] = target_le.fit_transform(df[target_col])
encoders[target_col] = target_le

# 3. Preparar Features y Target
X = df.drop(columns=drop_cols)
y = df[target_col]

# 4. Entrenamiento
model = LinearRegression()
model.fit(X, y)

# 5. Exportación
joblib.dump(model, 'modelo_final.pkl')
joblib.dump(encoders, 'codificadores.pkl')

print("✅ Entrenamiento completado. Archivos 'modelo_final.pkl' y 'codificadores.pkl' generados.")
print(f"Clases detectadas: {target_le.classes_}")