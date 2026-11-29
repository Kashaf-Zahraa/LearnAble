
from fastapi import FastAPI
from pydantic import BaseModel, Field
import joblib
import json
import pandas as pd
import os
from xgboost import XGBClassifier

app = FastAPI(title="LearnAble AI Prediction API")

# Paths
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR = os.path.join(BASE_DIR, "models")

CONFIG_PATH = os.path.join(MODEL_DIR, "hybrid_config.json")
PREPROCESSOR_PATH = os.path.join(MODEL_DIR, "preprocessor.pkl")
XGBOOST_PATH = os.path.join(MODEL_DIR, "xgboost_model.json")

# Load configuration
with open(CONFIG_PATH, "r") as f:
    config = json.load(f)

# Load preprocessing pipeline
preprocessor = joblib.load(PREPROCESSOR_PATH)

# Load XGBoost model
xgb_model = XGBClassifier()
xgb_model.load_model(XGBOOST_PATH)


# Input schema
class PredictionInput(BaseModel):
    previous_accuracy: float = Field(ge=0, le=1)
    recent_accuracy: float = Field(ge=0, le=1)
    total_attempts: int = Field(ge=0)
    previous_avg_time: float = Field(ge=0)
    question_previous_accuracy: float = Field(ge=0, le=1)
    question_previous_attempts: int = Field(ge=0)
    student_elo: float = 1200
    question_elo: float = 1200
    part: int = Field(ge=1, le=7)


@app.get("/")
def home():
    return {"message": "LearnAble AI API is running"}


@app.get("/health")
def health():
    return {
        "status": "healthy",
        "model": config["model_name"]
    }


@app.post("/predict")
def predict(data: PredictionInput):

    # Build features in the exact training order
    input_data = pd.DataFrame([data.model_dump()])
    input_data = input_data[config["feature_columns"]]

    # Apply the trained preprocessing pipeline
    processed_data = preprocessor.transform(input_data)

    # XGBoost probability
    xgb_probability = float(
        xgb_model.predict_proba(processed_data)[0][1]
    )

    # Elo probability
    elo_probability = 1 / (
        1 + 10 ** (
            (data.question_elo - data.student_elo) / 400
        )
    )

    # Hybrid probability
    hybrid_probability = (
        config["elo_weight"] * elo_probability
        + config["xgboost_weight"] * xgb_probability
    )

    return {
        "xgboost_probability": round(xgb_probability, 4),
        "elo_probability": round(elo_probability, 4),
        "predicted_correct_probability": round(
            hybrid_probability, 4
        )
    }
