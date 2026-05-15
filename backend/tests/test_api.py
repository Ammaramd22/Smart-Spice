import pytest
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)

def test_read_root():
    """Verify that the root endpoint returns the correct API metadata and 200 status."""
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["name"] == "Smart Spice Price Prediction API"
    assert "endpoints" in response.json()

def test_get_spices():
    """Verify that the /spices endpoint returns a list containing expected spice names."""
    response = client.get("/spices")
    assert response.status_code == 200
    assert isinstance(response.json(), list)
    assert "Cinnamon_rs_per_kg" in response.json()

def test_predict_next_invalid_spice():
    """Check that /predict_next returns 400 when an unknown spice name is provided."""
    response = client.get("/predict_next?spice=UnknownSpice")
    assert response.status_code == 400
    assert "not in dataset" in response.json()["detail"]

def test_predict_custom_valid():
    """Confirm that /predict_custom returns a numerical prediction given valid price lags."""
    payload = {
        "spice": "Cinnamon_rs_per_kg",
        "month": "2026-04-01",
        "lag1": 1500.0,
        "lag2": 1450.0
    }
    response = client.post("/predict_custom", json=payload)
    assert response.status_code == 200
    assert response.json()["spice"] == "Cinnamon_rs_per_kg"
    assert "prediction_rs_per_kg" in response.json()

def test_predict_custom_invalid_date():
    """Ensure /predict_custom rejects invalid month strings with a 400 error."""
    payload = {
        "spice": "Cinnamon_rs_per_kg",
        "month": "invalid-date",
        "lag1": 1500.0,
        "lag2": 1450.0
    }
    response = client.post("/predict_custom", json=payload)
    assert response.status_code == 400
    assert "Invalid 'month' format" in response.json()["detail"]
