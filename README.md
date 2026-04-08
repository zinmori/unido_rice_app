# UNIDO AfricaRice Quality Assessment App

A Flutter mobile application for rapid, field-level rice quality assessment, developed as part of the UNIDO AfricaRice Quality Assessment Challenge.

## Overview

This app enables commercial rice value-chain actors in Ghana to assess rice quality instantly using computer vision technology. The app runs completely offline and provides immediate quality metrics and classifications based on rice sample images.

## Features

### Core Functionality

- **User Profile**: Create and manage user profiles with role and organization
- **Image Capture**: Take photos or select from gallery with real-time guidance
- **AI Analysis**: On-device machine learning for rice quality assessment
- **Results Display**: Clear, actionable quality metrics with plain language explanations
- **History**: View and manage past analyses (up to 100 records)
- **Export**: Export analysis data to CSV for reporting

### Quality Metrics Provided

- **Grain Count & Structure**: Total, broken, long, medium, and short grain counts
- **Grain Colour Composition**: Black, chalky, red, yellow, and green percentages
- **Kernel Dimensions**: Average length, width, and length-to-width ratio
- **CIELAB Colour Values**: L* (lightness), a* (green-red), b\* (blue-yellow)

### Classifications (Based on AfricaRice Standards)

- **Milling Grade**: Premium, Grade 1, Grade 2, Grade 3
- **Grain Shape**: Bold, Medium, Slender
- **Grain Length Class**: Long, Medium, Short, or Mixed
- **Chalkiness Status**: Not Chalky or Chalky
- **Consistency Status**: Consistent, Mostly Consistent, or Mixed

### Quality Warnings

- Damaged/defective grains (black >10%)
- Immature grains (green >10%)
- Red-striped grains (red >10%)
- Fermented grains (yellow >10% in non-parboiled rice)

## Technical Requirements

### Supported Devices

- Android 5.0 (API 21) and higher
- Optimized for Android 9+ (API 28+)
- Designed for low-to-mid range devices (Samsung Galaxy A series, Tecno, Huawei)

### Offline Capability

- Full offline operation for image analysis
- Local SQLite database for data storage
- Optional GPS capture (user opt-in)

## Getting Started

### Prerequisites

- Flutter SDK 3.10.8 or higher
- Android Studio or VS Code with Flutter extensions
- Android device or emulator (API 21+)

### Installation

1. Clone the repository:

```bash
git clone <repository-url>
cd unido
```

2. Get dependencies:

```bash
flutter pub get
```

3. Add the TFLite model:
   - Place your `rice_quality_model.tflite` file in `assets/models/`

4. Run the app:

```bash
flutter run
```

### Building for Release

```bash
flutter build apk --release
```

The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── user_profile.dart
│   └── rice_analysis.dart
├── providers/                # State management
│   └── app_state.dart
├── screens/                  # UI screens
│   ├── profile_screen.dart
│   ├── disclaimer_screen.dart
│   ├── home_screen.dart
│   ├── capture_screen.dart
│   ├── results_screen.dart
│   ├── history_screen.dart
│   ├── settings_screen.dart
│   └── app_info_screen.dart
└── services/                 # Business logic
    ├── database_service.dart
    ├── model_inference_service.dart
    ├── classification_service.dart
    ├── image_validation_service.dart
    ├── location_service.dart
    └── export_service.dart
```

## Model Integration

The app uses TensorFlow Lite for on-device inference. To integrate your model:

1. Export your model to TFLite format
2. Place the model file as `assets/models/rice_quality_model.tflite`
3. Update `model_inference_service.dart` if your model has different input/output specifications

### Expected Model Format

- **Input**: [1, 224, 224, 3] tensor (batch, height, width, RGB channels)
- **Output**: Array containing grain counts, colour percentages, and dimensions

## Important Disclaimer

This tool is intended for indicative, field-level quality assessment only. It does NOT replace:

- Professional laboratory analysis
- Food safety certification

For official quality certification or food safety verification, please consult accredited laboratories and relevant authorities.

## Credits

- **UNIDO** - United Nations Industrial Development Organization
- **AfricaRice Center**
- **Zindi Community**

## License

This project is developed as part of the UNIDO AfricaRice Quality Assessment Challenge.
