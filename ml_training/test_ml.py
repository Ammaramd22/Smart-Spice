import os
import pandas as pd
import pytest

CSV_FILE = 'ml_training/data.csv'
TFLITE_MODEL = 'app/assets/ml/smart_spice_model.tflite'

def test_data_csv_exists():
    assert os.path.exists(CSV_FILE), f"Data CSV not found at {CSV_FILE}"

def test_data_csv_columns():
    df = pd.read_csv(CSV_FILE)
    assert 'Label' in df.columns, "CSV missing Label column"
    # name_2 is used in train_model.py
    assert 'name_2' in df.columns or 'name_1' in df.columns, "CSV missing image name column"

def test_tflite_model_exists():
    # Check if the model exists in the app assets
    assert os.path.exists(TFLITE_MODEL), f"TFLite model not found at {TFLITE_MODEL}"

def test_tflite_model_size():
    if os.path.exists(TFLITE_MODEL):
        size = os.path.getsize(TFLITE_MODEL)
        assert size > 1000, "TFLite model seems too small (empty or corrupted)"
