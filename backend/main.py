
from __future__ import annotations

import os
from pathlib import Path
from typing import Dict, List, Optional

import joblib
import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

BASE_DIR = Path(__file__).resolve().parent
DATA_PATH = BASE_DIR / "data" / "spice_prices_2023_2025.csv"
MODEL_DIR = BASE_DIR / "models"

# Column names in the CSV / model filenames
SPICE_COLUMNS = [
    "Cinnamon_rs_per_kg",
    "Pepper_rs_per_kg",
    "Cardamom_rs_per_kg",
    "Nutmeg_rs_per_kg",
    "Clove_rs_per_kg",
]

# Prefer *_rf.joblib (this matches train.py)
MODEL_FILES = {name: MODEL_DIR / f"{name}_rf.joblib" for name in SPICE_COLUMNS}


def load_df() -> pd.DataFrame:
    if not DATA_PATH.exists():
        raise FileNotFoundError(f"Missing data file: {DATA_PATH}")
    df = pd.read_csv(DATA_PATH, parse_dates=["month"]).sort_values("month")
    df = df.set_index("month")
    return df


_model_cache: Dict[str, object] = {}


def get_model(spice: str):
    if spice not in MODEL_FILES:
        raise HTTPException(status_code=400, detail=f"Unknown spice '{spice}'.")
    if spice in _model_cache:
        return _model_cache[spice]

    path = MODEL_FILES[spice]
    if not path.exists():
        raise HTTPException(status_code=500, detail=f"Model file not found for {spice}: {path.name}")

    model = joblib.load(path)
    _model_cache[spice] = model
    return model


def next_month_from(last_dt: pd.Timestamp) -> pd.Timestamp:
    # Move to first day of next month
    return (last_dt + pd.offsets.MonthBegin(1)).normalize()


class PredictCustomRequest(BaseModel):
    spice: str = Field(..., description="One of the SPICE_COLUMNS values")
    month: str = Field(..., description="Target month in ISO format, e.g. 2026-03-01")
    lag1: float = Field(..., description="Last month price")
    lag2: float = Field(..., description="Price 2 months ago")


app = FastAPI(title="Smart Spice Price Prediction API", version="1.0.0")

# FIX #3: Removed trailing spaces before commas in CORS config
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def root():
    return {
        "name": "Smart Spice Price Prediction API",
        "endpoints": ["/spices", "/predict_next?spice=...", "/predict_custom"],
    }


@app.get("/spices")
def spices() -> List[str]:
    return SPICE_COLUMNS


@app.get("/predict_next")
def predict_next(spice: str):
    """Predict the next month price using the latest two known months in the CSV."""
    df = load_df()

    if spice not in df.columns:
        raise HTTPException(status_code=400, detail=f"Spice '{spice}' not in dataset.")

    s = df[spice].dropna()
    if len(s) < 3:
        raise HTTPException(status_code=400, detail=f"Not enough history for '{spice}' to predict.")

    last_dt = s.index.max()
    target_dt = next_month_from(last_dt)

    lag1 = float(s.iloc[-1])
    lag2 = float(s.iloc[-2])

    X = pd.DataFrame(
        {
            "month_num": [int(target_dt.month)],
            "lag1": [lag1],
            "lag2": [lag2],
        }
    )

    model = get_model(spice)
    pred = float(model.predict(X)[0])

    return {
        "spice": spice,
        "last_known_month": str(last_dt.date()),
        "next_month": str(target_dt.date()),
        "lag1": lag1,
        "lag2": lag2,
        "prediction_rs_per_kg": round(pred, 2),
    }


@app.post("/predict_custom")
def predict_custom(req: PredictCustomRequest):
    """Predict a custom month price given lag1/lag2."""
    try:
        target_dt = pd.to_datetime(req.month)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid 'month' format. Use YYYY-MM-DD.")

    X = pd.DataFrame(
        {
            "month_num": [int(target_dt.month)],
            "lag1": [float(req.lag1)],
            "lag2": [float(req.lag2)],
        }
    )

    model = get_model(req.spice)
    pred = float(model.predict(X)[0])

    return {
        "spice": req.spice,
        "month": str(target_dt.date()),
        "lag1": float(req.lag1),
        "lag2": float(req.lag2),
        "prediction_rs_per_kg": round(pred, 2),
    }
