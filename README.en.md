<div align="center">

<img src="assets/icon/icon.png" alt="Filmara Logo" width="110" />

# Filmara (فیلم آرا)

**A cross-platform Flutter app for discovering movies & series, managing downloads, and tracking watch activity**

![Version](https://img.shields.io/badge/version-3.1.0%2B5-E5A93C?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?style=flat-square&logo=flutter&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Android%20TV%20%7C%20Quest%203%2F3S%20%7C%20Windows%20%7C%20iOS-34C77B?style=flat-square)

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
- **Download Manager & Smart External Players:** Track download progress with pause, resume, delete, and automatic player discovery on Android & Windows (`VLC`, `MPC-HC`, `MPC-BE`, `PotPlayer`, `KMPlayer`, `mpv`, and `Windows Media Player (Legacy)`), configurable default play/download mode, next-episode resolver, and preferred quality selection (silently prioritizing 10-bit encodes).
- **Offline Activity Tracking & Insights:** Track watched movies and individual series episodes with progress bars, watchlist, favorites, and **Watch Insights** (estimated watch time, top genres, monthly activity, and average series completion rate).
- **Offline Transfer Hub (QR, Wi-Fi & File):**
  - Compact **`FMR3`** no-cover QR format (**Base45 + zlib level 9**) using **ISO/IEC 18004 QR Version 40 Level-L Alphanumeric** — fitting hundreds of tracked titles or thousands of episodes in a single QR code, with automatic animated multi-frame QR fallback for larger libraries.
  - **Windows webcam QR scanning** with webcam compatibility check, permission prompt, and multi-webcam switcher (alongside mobile camera scanning).
  - Direct **local Wi-Fi (LAN)** transfer and **`.filmara` backup file** / text export & import. Imports merge non-destructively without overwriting existing entries.
- **In-App Update Checker & Installer:** Automatic and manual update checks via GitHub Releases with ABI/platform asset selection, **SHA-256** integrity verification, and native Android APK / Windows installer handoff.
- **Local Caching:** Hive-backed local cache for fast repeat loads.
- **Keyboard Shortcuts (Desktop):**
  - `Ctrl+K` or `/`: Open search
  - `Esc`: Go back
  - `F5` or `Ctrl+R`: Refresh home screen

## Content Source

All movie and series metadata, details, and download links in Filmara are fetched directly from **Film2Movie** (`https://www.f2mx.top`). Filmara is strictly a client interface and local tracking tool and does not host or store any media files.

## Supported Platforms

- **Android** (min SDK 24)
- **Android TV** (`LEANBACK_LAUNCHER` banner & D-pad friendly layout)
- **Meta Quest 3/3S** (sideloadable as a resizable 2D panel app)
- **Windows** (responsive desktop window)
- **iOS** (unsigned `.ipa`, installable via sideloading tools)

## Tech Stack

| Layer | Technology / Package |
| --- | --- |
| Framework & Language | Flutter / Dart `^3.11.3` |
| State Management | `provider` |
| Routing | `go_router` |
| Networking & HTML Parsing | `dio`, `html` |
| Local Storage & Caching | `hive`, `hive_flutter`, `cached_network_image` |
| Video & External Players | `video_player`, `video_player_win`, `url_launcher`, `android_intent_plus` |
| Offline Transfer (QR / LAN / File) | `qr_flutter`, `mobile_scanner`, `camera_windows`, `zxing2`, `image`, `archive` |
| Desktop & UI | `window_manager`, `shimmer` |

## Architecture

The project follows a layered **MVVM / Presenter + Repository** structure:

```text
lib/
├── core/
│   ├── constants/        # App constants and taxonomy definitions
│   ├── exceptions/       # Custom exception types
│   ├── network/          # Dio-based HTTP client
│   ├── platform/         # Native platform bridge (Android & Windows)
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

## Installation & Download

Download the latest release of **Filmara** for your platform from the table below:

| System | Download |
| :--- | :--- |
| **Android** | [![APK Universal](https://img.shields.io/badge/APK-Universal-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Universal.apk) <br> [![APK ARMv8](https://img.shields.io/badge/APK-ARMv8-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Armv8a.apk) |
| **Android TV** | [![APK Universal](https://img.shields.io/badge/APK-Universal-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Universal.apk) |
| **Quest 3/3S** | [![APK ARMv8](https://img.shields.io/badge/APK-ARMv8-0467DF?style=flat-square&logo=meta&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Armv8a.apk) |
| **Windows** | [![Setup x64](https://img.shields.io/badge/Setup-x64-0078D4?style=flat-square&logo=windows&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-windows-x64-setup.exe) <br> [![Portable x64](https://img.shields.io/badge/Portable-x64-0078D4?style=flat-square&logo=windows&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-windows-x64-portable.zip) |
| **iOS** | [![IPA Unsigned](https://img.shields.io/badge/IPA-Unsigned-333333?style=flat-square&logo=apple&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-iOS-unsigned.ipa) |

> **iOS Security & Sideloading Note:** The `.ipa` file is **unsigned**. To install it, you must use a sideloading app such as **AltStore** or **SideStore**. Although issues with an Apple ID after sideloading are super rare, any issue that happens to your Apple ID in the future is strictly at your own risk, and the developer takes no responsibility.

### Building from Source (Optional)

If you would like to rebuild Filmara yourself from source, follow the steps below:

#### Prerequisites

- **Flutter SDK** compatible with Dart `^3.11.3`
- Platform build tooling (Android SDK / Visual Studio for Windows)

#### Setup & Run

```bash
# Clone the repository
git clone https://github.com/John-6670/Filmara.git
cd Filmara

# Install dependencies
flutter pub get

# Run the app
flutter run              # Default connected device
flutter run -d windows   # Windows desktop
```

### Release Builds

```bash
# Android
flutter build apk --release
flutter build appbundle --release

# Windows
flutter build windows --release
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
