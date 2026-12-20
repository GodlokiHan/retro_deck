# RetroDeck

A cross-platform, Winamp-inspired modular retro music player built with Flutter and `media_kit`.

RetroDeck splits playback into three classic skeuomorphic windows—**Transport**, **Album Art**, and **Playlist Editor**—featuring customizable themes, `.rdtheme.zip` skin archives, embedded cover art extraction, a live segmented LCD spectrum visualizer, and Android notification/lockscreen media controls.

## Features

- **Modular Retro UI:** Separate Transport deck, Album Art viewer, and searchable Playlist Editor windows styled with classic beveled borders and monospace LCD readouts.
- **Theme Studio & `.rdtheme.zip` Skins:** Customize color channels live, attach background wallpapers, persist custom themes locally (`custom_themes.json`), and import/export shareable `.rdtheme.zip` skin archives.
- **Embedded Album Art Extraction:** Zero-dependency binary parser supporting ID3v2 (`APIC`/`PIC` for MP3), FLAC metadata picture blocks, and MP4/M4A `covr` atoms, with automatic JPEG/PNG signature scanning and same-directory folder art fallback (`cover.jpg`, `folder.jpg`, `front.jpg`, `artwork.jpg`).
- **Live LCD Spectrum Visualizer:** Custom-painted segmented frequency bars with peak-hold indicators synced to the active theme colors.
- **Linux Desktop Support:** Native `libmpv` playback via `media_kit`, borderless window dragging via `window_manager`, and locale/X11 startup handling (`LC_ALL=C.UTF-8`, `GDK_BACKEND=x11`) for Wayland desktops.
- **Android Lockscreen & Notification Controls:** Wired via `audio_service` with `MediaSession` foreground playback, album artwork thumbnails, seek bar, and Prev / Play-Pause / Stop / Next controls.

## Tech Stack

- **Framework:** Flutter / Dart (`>=3.x`)
- **Audio Engine:** [`media_kit`](https://pub.dev/packages/media_kit) (`libmpv`)
- **Android Background Audio:** [`audio_service`](https://pub.dev/packages/audio_service)
- **File & Skin Handling:** `file_picker`, `archive`, `path_provider`
- **Desktop Windowing:** `window_manager`

## Project Structure

```text
lib/
├── main.dart                         # App entry, 3-window layout, player & AudioService wiring
├── models/
│   └── retro_theme.dart              # Theme schema and built-in retro presets
├── services/
│   ├── artwork_extractor.dart        # ID3v2, FLAC, MP4 cover art parser + folder fallback
│   ├── retro_audio_handler.dart      # Android MediaSession / notification handler
│   └── theme_repository.dart         # Local JSON persistence & .rdtheme.zip import/export
└── widgets/
    ├── lcd_spectrum_visualizer.dart  # Segmented frequency bar visualizer with peak-hold
    ├── retro_window.dart             # Beveled window frame and retro buttons
    └── theme_studio_dialog.dart      # Live theme editor, wallpaper picker & zip import/export
```

## Getting Started

### Prerequisites

- Flutter SDK installed and configured
- **Linux:** `libmpv` development libraries (`media_kit_libs_linux`)
- **Android:** Android SDK / emulator or a physical device with USB or wireless debugging enabled

### Install Dependencies

```bash
flutter pub get
```

### Run on Linux Desktop

```bash
env LC_ALL=C.UTF-8 GDK_BACKEND=x11 flutter run -d linux
```

> **Note:** If `flutter run -d linux` hits a DDS WebSocket disconnect on your desktop environment, launch the built bundle directly after building:
>
> ```bash
> env LC_ALL=C.UTF-8 GDK_BACKEND=x11 ./build/linux/x64/debug/bundle/retro_deck
> ```

### Run on Android

```bash
flutter devices
flutter run -d <device_id>
```

### Build Release APK

```bash
flutter build apk --release
```

The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

## License

This project is open source. Add a `LICENSE` file (such as MIT) if you plan to accept contributions or allow redistribution.