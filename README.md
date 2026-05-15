# Smart Spice (Flutter + Python Price Prediction)

This repo combines:
- **Flutter mobile app** (Firebase auth + screens)
- **Python FastAPI backend** that serves the trained **joblib** spice price prediction models

## Folder structure
- `app/` → Flutter project
- `backend/` → FastAPI server (`models/`, `data/`, `main.py`)

## 1) Run the backend (Python)

From `backend/`:

```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Test in browser:
- `http://localhost:8000/spices`
- `http://localhost:8000/predict_next?spice=Cinnamon_rs_per_kg`

## 2) Run the Flutter app

From `app/`:

```bash
cd app
flutter pub get
flutter run
```

### Important (API base URL)
In `app/lib/features/price/price_prediction_screen.dart`:
- Android **emulator** uses: `http://10.0.2.2:8000`
- Real **phone** needs your PC LAN IP, e.g. `http://192.168.1.20:8000`

## Notes
- The `/predict_next` endpoint predicts **next month** using the last 2 months in `backend/data/spice_prices_2023_2025.csv`.
- You can also build a custom screen to call `/predict_custom` if you want manual lag inputs.
