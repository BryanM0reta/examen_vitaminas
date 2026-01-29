import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.linear_model import LinearRegression
from sklearn.preprocessing import LabelEncoder
import joblib

# 1. Cargar datos
df = pd.read_csv('vitamin_deficiency_disease_dataset_20260123.csv')

# 2. Preprocesamiento
df['alcohol_consumption'] = df['alcohol_consumption'].fillna('None')

target_col = 'disease_diagnosis'
drop_cols = [target_col, 'symptoms_list'] 
cat_cols = ['gender', 'smoking_status', 'alcohol_consumption', 'exercise_level', 
            'diet_type', 'sun_exposure', 'income_level', 'latitude_region']

encoders = {}

for col in cat_cols:
    le = LabelEncoder()
    df[col] = le.fit_transform(df[col].astype(str))
    encoders[col] = le

target_le = LabelEncoder()
df[target_col] = target_le.fit_transform(df[target_col])
encoders[target_col] = target_le

# 3. Preparar Features y Target
X = df.drop(columns=drop_cols)
y = df[target_col]

# 4. Entrenamiento
model = LinearRegression()
model.fit(X, y)

# 5. Exportación (AQUÍ VA EL CAMBIO)
# Guardamos el orden exacto de las columnas que el modelo aprendió
encoders['feature_names'] = X.columns.tolist() 

joblib.dump(model, 'modelo_final.pkl')
joblib.dump(encoders, 'codificadores.pkl')

print("✅ Entrenamiento completado.")
print(f"Columnas registradas: {len(encoders['feature_names'])}")
print(f"Clases detectadas: {target_le.classes_}")