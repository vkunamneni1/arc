# A.R.C. Neural Energy OS

> **Autonomous Residential Controller** — A neobrutalist energy management system powered by AI

![Version](https://img.shields.io/badge/version-4.0-FF3B3B?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.x-3B82F6?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-22C55E?style=flat-square)

## Overview

A.R.C. is a cutting-edge home energy management application featuring:

- **Real-time Energy Monitoring** — Solar, battery, grid, and consumption tracking
- **AI-Powered Predictions** — Neural network forecasting with Gemini integration
- **Smart Automation** — Rule-based energy optimization
- **Device Discovery** — Automatic detection of energy devices on your network
- **Neobrutalist Design** — Bold, compact UI with red/blue color scheme

## Design System v4.0 — NEOBRUTALIST

| Element | Style |
|---------|-------|
| **Colors** | Electric Red `#FF3B3B` / Electric Blue `#3B82F6` |
| **Typography** | Space Grotesk (bold) + JetBrains Mono (data) |
| **Borders** | Sharp corners, thick borders (2-4px) |
| **Shadows** | Hard shadows, no blur, 4px offset |
| **Spacing** | Compact (xs=2, sm=4, md=8, lg=12, xl=16) |

## Getting Started

### Prerequisites

- Flutter SDK 3.x+
- Dart SDK 3.x+
- iOS Simulator / Android Emulator / Chrome

### Installation

```bash
# Clone the repository
git clone <repo-url>
cd arc/mobile

# Install dependencies
flutter pub get

# Set up environment (optional - for AI features)
cp .env.example .env
# Add your Gemini API key to .env

# Run the app
./run.sh
# Or manually:
flutter run
```

### Environment Variables

Create a `.env` file with:

```env
GEMINI_API_KEY=your_api_key_here
```

## Project Structure

```
lib/
├── core/
│   ├── theme/
│   │   └── arc_design_system.dart    # Neobrutalist design tokens
│   └── services/
│       ├── gemini_service.dart       # AI integration
│       └── device_discovery_service.dart
├── features/
│   ├── dashboard/                    # Main energy dashboard
│   ├── devices/                      # Device management
│   ├── analytics/                    # Energy analytics
│   ├── automation/                   # Smart rules
│   ├── ai/                          # Neural chat interface
│   └── settings/                    # System configuration
└── main.dart                        # App entry point
```

## Features

### 🏠 Dashboard (COMMAND CENTER)
- Live energy flow visualization
- Real-time solar/battery/grid metrics
- AI predictions with confidence scores
- 24-hour production chart

### 📱 Devices
- Network device discovery
- Support for solar inverters, batteries, EV chargers, smart meters
- Real-time device status

### 📊 Analytics
- Daily/weekly/monthly/yearly views
- Production vs consumption charts
- Savings and CO₂ tracking

### ⚡ Automation
- Peak shaving rules
- Solar priority mode
- EV smart charging
- Storm preparation
- Time-of-use optimization

### 🧠 Neural Interface
- Gemini AI integration
- Natural language queries
- Energy optimization suggestions
- Real-time inference stats

## Scripts

```bash
# Run development server
./run.sh

# Run on specific device
./run.sh ios      # iOS Simulator
./run.sh android  # Android Emulator
./run.sh chrome   # Chrome Web
./run.sh macos    # macOS Desktop

# Build release
flutter build apk --release    # Android
flutter build ios --release    # iOS
flutter build web --release    # Web
```

## Tech Stack

- **Framework**: Flutter 3.x
- **State Management**: Riverpod
- **AI**: Google Gemini API
- **Storage**: Hive (local), SharedPreferences
- **Fonts**: Google Fonts (Space Grotesk, JetBrains Mono)

## License

MIT License — see [LICENSE](LICENSE) for details.

---

**Built with ⚡ by A.R.C. Team**
