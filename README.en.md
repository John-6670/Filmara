<div align="center">

<img src="assets/icon/icon.png" alt="Filmara Logo" width="110" />

# Filmara (فیلم آرا)

**A cross-platform Flutter app for discovering movies & series, managing downloads, and tracking watch activity**

![Version](https://img.shields.io/badge/version-3.0.0%2B4-E5A93C?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?style=flat-square&logo=flutter&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Windows%20%7C%20Web-34C77B?style=flat-square)

[فارسی](README.md) | **English**

</div>

---

## Overview

**Filmara (فیلم آرا)** is a **Flutter** application for browsing, searching, downloading, and tracking movies and TV series with a full Persian (RTL) interface and the dark **Obsidian Cinema** theme. All watch history, watchlists, favorites, and preferences are stored locally and offline on your device, with no account required and QR-based transfer between devices.

## Key Features

- **Obsidian Cinema UI:** Material 3 dark theme with full RTL support, a floating pill bottom navigation bar on mobile, and a responsive `NavigationRail` on wide screens (840px breakpoint).
- **Discovery & Browse:** Curated home feed plus a dedicated Browse screen with filters for type (movie/series), genre, dubbed status, release year, and sorting (highest rated, newest, release year).
- **Search & Recent Queries:** Fast search with filter/sort sheets and local search history (up to 10 recent queries).
- **Rich Detail Pages:** Synopsis, genres, cast & crew, similar titles, media badges, and download links grouped by season and quality.
- **Inline Trailer Playback:** Built-in preview and fullscreen trailer player with configurable autoplay and start-muted preferences.
- **Cast & Crew Pages:** Dedicated person detail screen showcasing profiles and related titles.
- **Built-in Download Manager:** Track download progress with pause, resume, delete, and direct playback via your chosen player (System default, `KMPlayer`, `VLC`, or `MX Player`).
- **Offline Activity Tracking & Insights:** Track watched movies and individual series episodes with progress bars, watchlist, favorites, and **Watch Insights** (estimated watch time, top genres, monthly activity, and average series completion rate).
- **Offline QR Transfer:** Export and import activity bundles via QR codes (camera scanning on mobile/web, manual backup text code on Windows). Imports merge non-destructively without overwriting existing entries.
- **Local Caching:** Hive-backed local cache for fast repeat loads.
- **Keyboard Shortcuts (Desktop/Web):**
  - `Ctrl+K` or `/`: Open search
  - `Esc`: Go back
  - `F5` or `Ctrl+R`: Refresh home screen

## Supported Platforms

- **Android** (min SDK 24)
- **Windows** (responsive desktop window, default 1100×760, minimum 420×720)
- **Web**

## Tech Stack

| Layer | Technology / Package |
| --- | --- |
| Framework & Language | Flutter / Dart `^3.11.3` |
| State Management | `provider` |
| Routing | `go_router` |
| Networking & HTML Parsing | `dio`, `html` |
| Local Storage & Caching | `hive`, `hive_flutter`, `cached_network_image` |
| Video & External Players | `video_player`, `url_launcher`, `android_intent_plus` |
| Offline Transfer (QR) | `qr_flutter`, `mobile_scanner`, `archive` |
| Desktop & UI | `window_manager`, `shimmer` |

## Architecture

The project follows a layered **MVVM / Presenter + Repository** structure:

```text
lib/
├── core/
│   ├── constants/        # App constants and taxonomy definitions
│   ├── exceptions/       # Custom exception types
│   ├── network/          # Dio-based HTTP client
│   ├── routes/           # GoRouter configuration
│   ├── services/         # Cache, settings, downloads, QR transfer, and parsers
│   ├── theme/            # Obsidian Cinema dark theme
│   └── utils/            # Helpers (stats, quality, episodes, sharing)
├── data/
│   ├── models/           # Data models (media, home, download, user)
│   └── repositories/     # Repository interfaces and implementations
├── presenters/           # Business logic (Home, Search, Detail)
├── providers/            # State management & dependency injection (Provider)
├── presentation/
│   ├── screens/          # Screens (Home, Browse, Search, Detail, Person, Downloads, Profile, Settings)
│   └── widgets/          # Reusable UI widgets
└── main.dart             # App entry point & Windows configuration
```

## Getting Started

### Prerequisites

- **Flutter SDK** compatible with Dart `^3.11.3`
- Platform build tooling (Android SDK / Visual Studio for Windows / Chrome for Web)

### Installation & Run

```bash
# Clone the repository
git clone https://github.com/John-6670/Filmara.git
cd Filmara

# Install dependencies
flutter pub get

# Run the app
flutter run              # Default connected device
flutter run -d windows   # Windows desktop
flutter run -d chrome    # Web
```

### Release Builds

```bash
# Android
flutter build apk --release
flutter build appbundle --release

# Windows
flutter build windows --release

# Web
flutter build web --release
```

### Analysis & Tests

```bash
flutter analyze
flutter test
dart format .
```

### Regenerating Icons & Splash Screen

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## Privacy & Local Data

Filmara has no backend server or cloud authentication. All user activity (watched history, series progress, watchlist, favorites, recent searches, and settings) is stored offline on the device and can be erased or transferred between devices via QR code at any time from **Settings**.
