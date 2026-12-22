# RushHush Mobile

[简体中文](./README.md) · **English**

The cross-platform mobile client for **RushHush** (iOS / Android), built with **Flutter (Dart SDK `>=3.4.0 <4.0.0`)**. CI is pinned to **Flutter `3.29.3`**.

## Features & Architecture

- **Multi-Instance Manager**: Save and switch between multiple self-hosted RushHush servers (`instance_store.dart`).
- **REST & WebSocket Clients**: Auth, channels, messaging, and voice signaling (`api_client.dart`, `ws_client.dart`).
- **Complete Screen Flow**: Login, channels & instances, active voice call, text chat, Game LAN, and settings screens (`lib/screens/`).
- **Dual-Mode Transport Abstraction (`transport.dart`)**: Unified `TransportAdapter` designed for:
  - **SFU Path**: `livekit_client` / native WebRTC for large rooms, privacy mode, and fallback.
  - **EasyTier P2P Path (`easytier_ffi.dart`)**: Dynamic-library loading for LGPL-3.0 compliance:
    - Android: `android/app/src/main/jniLibs/<abi>/libeasytier_ffi.so` (JNI / FFI)
    - iOS: `ios/Frameworks/EasyTier.framework` (Swift / C FFI)
- **Phase 3 Roadmap**: Android Foreground Service keep-alive and iOS CallKit / AVAudioSession background audio & Bluetooth routing.

## Directory Structure

```text
lib/
├── main.dart                     # Flutter app entrypoint
├── core/
│   ├── api_client.dart           # REST API client
│   ├── app_controller.dart       # Global app controller/state
│   ├── easytier_ffi.dart         # EasyTier dynamic-library FFI wrapper
│   ├── instance_store.dart       # Multi-instance local persistence
│   ├── protocol.dart             # Dart models aligned with rushhush-docs/specs/
│   ├── transport.dart            # TransportAdapter abstraction
│   └── ws_client.dart            # WebSocket signaling client
├── screens/
│   ├── channels_screen.dart      # Channels & instances home screen
│   ├── chat_screen.dart          # Text & companion chat screen
│   ├── game_lan_screen.dart      # Game LAN screen
│   ├── login_screen.dart         # Connection & login screen
│   ├── settings_screen.dart      # Audio routing, privacy & settings
│   └── voice_call_screen.dart    # Active voice call screen
├── theme/
│   └── app_theme.dart            # Graphite tokens aligned with ui-spec.md
└── widgets/
    └── rush_widgets.dart         # Reusable UI components
```

## Prerequisites & Commands

- **Dart SDK**: `>=3.4.0 <4.0.0` (recommended: **Flutter `3.29.3`** to match CI)

```bash
# Install packages
flutter pub get

# Static analysis
flutter analyze

# Run tests
flutter test

# Build Android release APK (after generating native android/ project)
flutter build apk --release
```

> If native `android/` or `ios/` folders are not yet present in your checkout, run `flutter create .` while preserving `lib/` and `pubspec.yaml`.

## GitHub Actions & Releases

- `.github/workflows/ci.yml` — Runs strict `flutter analyze` and `flutter test` on Flutter `3.29.3`.
- `.github/workflows/release.yml` — Packages artifacts and publishes GitHub Releases on `v*` tags.

## Ecosystem

[`rushhush-docs`](https://github.com/RushHush/rushhush-docs) · [`rushhush-server`](https://github.com/RushHush/rushhush-server) · [`rushhush-web`](https://github.com/RushHush/rushhush-web) · [`rushhush-desktop`](https://github.com/RushHush/rushhush-desktop) · [`rushhush-mobile`](https://github.com/RushHush/rushhush-mobile) · [`rushhush-website`](https://github.com/RushHush/rushhush-website)

## Specifications

See [`rushhush-docs`](https://github.com/RushHush/rushhush-docs) for protocol contracts and UI specifications.
