# KrishiAI — Precision Irrigation & Smart Farming System

A Flutter-based mobile application for precision irrigation management and smart agriculture. KrishiAI helps farmers optimize water usage, monitor crop health, predict soil moisture, and diagnose plant diseases through data-driven ML models and real-time weather analytics.

---

## 🌟 Key Features

### 🌦️ Real-Time Weather Integration
- Real-time weather data powered by OpenWeatherMap API.
- Hourly and 5-day weather forecasts.
- Automated location-based weather tracking and impact analysis.

### 💧 AI Irrigation Scheduling & Soil Moisture Prediction
- **Irrigation Planning**: AI recommendations based on crop type, crop stage, soil type, and climate evapotranspiration ($ET_o$).
- **Soil Moisture Predictor**: ML-powered XGBoost model predicting soil moisture percentages, watering urgency badges, and actionable advice.

### 🚨 Severity-Based Alert System
- Automated warning alerts for adverse weather and soil conditions:
  - Heavy rainfall & flooding risk
  - High wind speed warnings
  - Extreme heat stress notifications
  - Low humidity & drought alerts
- Actionable farming recommendations tailored to alert severity.

### 🌱 Plant Disease Diagnosis
- AI-powered computer vision model for plant disease detection.
- Multi-crop support (Wheat, Rice, Maize, Cotton, Tomato, Potato, Sugarcane, etc.).
- Instant confidence scoring, diagnostic breakdown, and treatment guidelines.

### 👤 Profile & Canonical Location Management
- In-memory cached profile retrieval via `UserRepository`.
- GPS auto-location detection & interactive OpenStreetMap picker.
- Canonical `LocationModel` pairing GPS coordinates with country/state/city metadata.

### 💾 Offline Resilience & Subcollection History
- **Offline Caching**: Automatically persists weather data and last successful predictions locally (`CacheService`).
- **Prediction History**: Separate prediction logs saved to `users/{uid}/predictions/{id}` subcollection, keeping root user profiles clean.

---

## 🏛️ System Architecture

KrishiAI follows a **Clean Layered Architecture** (**UI $\rightarrow$ Controller/ViewModel $\rightarrow$ Repository $\rightarrow$ Service $\rightarrow$ Model**):

```text
lib/
├── core/
│   ├── config/
│   │   └── app_config.dart         # Environment-based API endpoints & configurations
│   └── errors/
│       └── app_exception.dart      # Centralized error types (NetworkException, ServerException, etc.)
│
├── models/                         # Strongly typed domain models
│   ├── user_profile_model.dart     # User profile metadata
│   ├── weather_model.dart          # OpenWeatherMap response model
│   ├── soil_moisture_model.dart    # Soil moisture prediction requests & responses
│   ├── irrigation_prediction_model.dart # Irrigation schedule prediction model
│   ├── disease_prediction_model.dart    # Plant disease diagnosis response model
│   ├── location_model.dart         # Canonical location coordinates + regional info
│   └── alert_model.dart            # System alert data model
│
├── services/                       # Network & external API client services
│   ├── api_client.dart             # Resilient HTTP client (timeout, exponential retries, logging)
│   ├── weather_service.dart        # OpenWeatherMap API service with offline fallback
│   ├── soil_moisture_service.dart  # Soil moisture ML prediction service
│   ├── irrigation_service.dart     # AI Irrigation schedule microservice
│   ├── disease_diagnosis_service.dart # Multipart ML disease diagnosis service
│   ├── firebase_service.dart       # Firebase Auth & Firestore helper
│   └── cache_service.dart          # Local offline persistence manager
│
├── repositories/
│   └── user_repository.dart        # In-memory user caching & prediction subcollection history
│
├── controllers/
│   └── soil_moisture_controller.dart # State management & business logic
│
├── screens / views
│   ├── home_page.dart              # Main dashboard
│   ├── soil_moisture_screen.dart   # Soil moisture prediction screen
│   ├── irrigation_schedule_screen.dart # Irrigation schedule planning screen
│   ├── plant_diagnosis_screen.dart # Plant disease diagnosis screen
│   ├── weather.dart                # Detailed weather forecast UI
│   ├── alert_system.dart           # Weather & irrigation alerts screen
│   ├── profile_page.dart           # User profile & location configuration
│   ├── map_screen.dart             # OpenStreetMap location picker
│   ├── login.dart                  # User authentication login
│   └── sign_up.dart                # User registration
│
└── main.dart                       # Application entry point
```

---

## 🛠️ Technology Stack

- **Framework**: Flutter (Dart SDK)
- **Backend & Auth**: Firebase Auth, Cloud Firestore
- **State & Repository Pattern**: In-memory caching + `ChangeNotifier` / `UserRepository`
- **APIs & ML Microservices**:
  - OpenWeatherMap API
  - Soil Moisture XGBoost Prediction Service
  - AI Irrigation Microservice
  - Plant Disease Microservice
- **Maps & Geolocation**: `flutter_map`, OpenStreetMap tiles, `geolocator`, `geocoding`

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (`^3.7.2` or higher)
- Dart SDK
- Android Studio / VS Code with Flutter extension
- Android AVD Emulator or Physical Device

### Installation

1. **Clone the Repository**
   ```bash
   git clone https://github.com/your-username/precision-irrigation-system.git
   cd precision-irrigation-system
   ```

2. **Install Dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Centralized Settings**
   - Base URLs and API keys are centralized in [`lib/core/config/app_config.dart`](file:///c:/Users/kmchw/OneDrive/Documents/krishi_ai/lib/core/config/app_config.dart).
   - Configure environments (`Environment.dev`, `Environment.staging`, `Environment.prod`) or update API keys as needed in `AppConfig`.

4. **Run the Application**
   ```bash
   flutter run
   ```

---

## 🔒 Security & Best Practices

- **Centralized Config**: API keys & endpoints managed via `AppConfig`.
- **Resilient Requests**: Automatic retry backoffs and request timeouts managed centrally by `ApiClient`.
- **User Privacy & Clean Database**: Prediction logs are stored isolated in subcollections (`users/{uid}/predictions/{id}`).
- **Typed Exception Handling**: User-facing UI displays clean, actionable error messages instead of raw crash traces.

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
