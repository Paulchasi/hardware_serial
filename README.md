# Hardware Serial Sensor Streamer

Hardware Serial is a Flutter application that streams Android sensor data over a USB
CDC-ACM connection. The app is designed for minimum Android API 19 while keeping the
code compatible with API 16 where possible. It targets the most recent stable Flutter
SDK.

## Features

- Real-time accelerometer, gyroscope, magnetometer, and ambient light streaming.
- USB CDC-ACM serial transmission with CSV and JSONL formatting.
- Configurable sampling rates (10/25/50/100 Hz) and framing.
- MVVM architecture powered by Riverpod.
- Diagnostics dashboard for throughput and latency monitoring.
- Logging to local storage with share/export support.

## Getting Started

1. Install the Flutter stable toolchain and run `flutter pub get`.
2. Connect an Android device with developer mode enabled.
3. Build and run the application:
   ```bash
   flutter run
   ```

## Android Configuration

- The Android module sets `minSdkVersion` to **19** to satisfy plugin requirements, but the
  code avoids APIs newer than 16 when possible.
- `targetSdkVersion` is aligned with Flutter stable defaults.
- `android/app/src/main/AndroidManifest.xml` declares USB host support and intent filters.
- `assets/device_filter.xml` lists USB CDC-ACM device classes; update with custom VID/PID
  as needed.

## Building APKs

```bash
flutter build apk --debug
flutter build apk --release
```

## Testing

```bash
flutter test
```

Refer to inline documentation for details on extending services, adding filters, or
integrating new transport layers.
