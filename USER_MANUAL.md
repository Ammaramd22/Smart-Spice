# Smart Spice User Manual

Welcome to the **Smart Spice** project! This document serves as a comprehensive guide to understanding, setting up, and using the various components of the Smart Spice system.

Smart Spice is a full-stack platform designed to assist in spice agriculture workflows. It features disease detection, price prediction, and live auctions.

---

## 📋 Table of Contents
1. [System Architecture](#1-system-architecture)
2. [Prerequisites](#2-prerequisites)
3. [Component 1: Python FastAPI Backend](#3-component-1-python-fastapi-backend)
4. [Component 2: Flutter Mobile App](#4-component-2-flutter-mobile-app)
5. [Component 3: ML Training for Disease Detection](#5-component-3-ml-training-for-disease-detection)
6. [Testing the Application](#6-testing-the-application)

---

## 1. System Architecture

The project is divided into three main directories:

- **`app/`**: A Flutter mobile application offering user features like live auctions, price predictions, and disease detection. It connects to Firebase (Firestore) and the FastAPI backend.
- **`backend/`**: A Python-based FastAPI server that hosts Machine Learning models (Random Forest) for predicting future spice prices based on historical CSV data.
- **`ml_training/`**: A collection of Python scripts for training a MobileNetV2-based TensorFlow Lite image classification model, used in the Flutter app to detect plant diseases.

---

## 2. Prerequisites

Ensure you have the following installed on your machine before setting up the project:
- **Python 3.8+**
- **Flutter SDK** (and Dart)
- **Node.js & npm** (optional, for any additional tooling)
- **Firebase Account** (for Firestore Database and Auth)
- IDE of your choice (VS Code, Android Studio, etc.)

---

## 3. Component 1: Python FastAPI Backend

The backend serves price prediction data based on Random Forest models.

### Setup & Running

1. Open a terminal and navigate to the backend directory:
   ```bash
   cd backend
   ```
2. Create and activate a virtual environment:
   ```bash
   python -m venv .venv
   # Windows:
   .venv\Scripts\activate
   # macOS/Linux:
   source .venv/bin/activate
   ```
3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Run the backend server:
   ```bash
   uvicorn main:app --reload --host 0.0.0.0 --port 8000
   ```

### API Endpoints
- `GET /`: Health check and available endpoints.
- `GET /spices`: Returns a list of supported spices (e.g., Cinnamon, Pepper, Cardamom).
- `GET /predict_next?spice={spice_name}`: Predicts the price for the upcoming month based on historical data.
- `POST /predict_custom`: Returns price prediction for a custom date given specific lag pricing.

> **Note:** Ensure your application connects to the right base URL. On an Android Emulator, use `http://10.0.2.2:8000`. On a physical device, use your computer's local IP address (e.g., `http://192.168.1.X:8000`).

---

## 4. Component 2: Flutter Mobile App

The Flutter app is the primary interface for the users. It heavily relies on Firebase.

### Firebase Setup
1. Create a Firebase Project in the [Firebase Console](https://console.firebase.google.com/).
2. Add an Android App (package name from `android/app/src/main/AndroidManifest.xml`) and an iOS App (Bundle ID).
3. Download the configuration files:
   - Place `google-services.json` in `app/android/app/`.
   - Place `GoogleService-Info.plist` in `app/ios/Runner/`.
4. Deploy the Firestore Security Rules found in `firestore.rules`.

### Firestore Collections Used
- **`auctions`**: Stores live, scheduled, and ended auctions (contains `title`, `startPrice`, `currentBid`, etc.).
- **`auctions/{auctionId}/bids`**: A subcollection storing the bid history for each auction.

### Running the App
1. Navigate to the app directory:
   ```bash
   cd app
   ```
2. Fetch Flutter packages:
   ```bash
   flutter pub get
   ```
3. Run the app on an emulator or a connected device:
   ```bash
   flutter run
   ```

---

## 5. Component 3: ML Training for Disease Detection

The ML scripts are used to generate the TensorFlow Lite model required by the Flutter app.

### How it Works
The `train_model.py` script leverages a pre-trained **MobileNetV2** model. It performs transfer learning on images located in a `photos/` directory, mapped by the labels in `data.csv`.

### Training the Model
1. Place your training dataset images inside `ml_training/photos/`.
2. Ensure `ml_training/data.csv` correctly maps image filenames to their respective labels.
3. Run the training script:
   ```bash
   cd ml_training
   python train_model.py
   ```
4. The script will train the model, convert it into TensorFlow Lite format, and output `smart_spice_model.tflite`.
5. Move this `.tflite` file into the `app/assets/` directory (and ensure it's declared in `pubspec.yaml`) to enable disease detection in the app.

---

## 6. Testing the Application

The project embraces automated testing. Please refer to `README_TESTING.md` for complete guidelines.
- **Backend Tests:** Run tests inside `backend/tests/` to verify prediction logic and API functionality.
- **Flutter Tests:** Run `flutter test` in the `app/` folder to execute unit and widget tests.

---
*Generated for the Smart Spice Team.*
