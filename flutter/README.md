# Teacher Sathi – Android App

Teacher Sathi is a Flutter-based Android application that helps teachers scan checked answer sheets, automatically recognize handwritten marks, manage student results and synchronize data with the school dashboard.

## Features

- Email-based authentication with six-digit verification codes
- Class, student and exam management
- AI-powered answer sheet scanning
- Handwritten digit recognition and OCR
- Offline data storage and automatic synchronization
- Marks review, correction and duplicate detection
- Voice feedback and audio notifications
- Excel and CSV export

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter & Dart | Mobile application |
| Riverpod | State management |
| GoRouter | Navigation |
| OpenCV | Image processing |
| TensorFlow Lite | Handwritten digit recognition |
| Google ML Kit | Text recognition |
| Drift & SQLite | Local database |
| Next.js | Dashboard and backend |

## Getting Started

### Prerequisites

- Flutter SDK
- Android SDK
- Node.js and npm
- Android emulator or physical device

### 1. Set Up the Dashboard

Run the following commands from the Flutter directory.

```sh
cd ../nextjs
npm ci --legacy-peer-deps
cp -n .env.example .env.local
openssl rand -hex 32
```

Configure `.env.local` using the [environment example](../nextjs/.env.example).

| Variable | Configuration |
|---|---|
| `BETTER_AUTH_SECRET` | Generated secret key |
| `ADMIN_EMAILS` | Administrator email address |
| `DATABASE_URL` | Leave empty for local PGlite storage |
| `RESEND_API_KEY` | Leave empty to display test emails in the terminal |

Start the development server.

```sh
npm run dev
```

Open [localhost:3000](http://localhost:3000), sign in as an administrator, create classes, add students and assign teachers.

### 2. Run the Flutter App

Open another terminal inside the Flutter directory.

```sh
flutter pub get
flutter run
```

### 3. Connect to the Server

Select **School server** on the login screen and enter the appropriate address.

| Environment | Server URL |
|---|---|
| Android emulator | `http://10.0.2.2:3000` |
| Physical Android device over USB | `http://127.0.0.1:3000` |
| Production server | `https://school.example.com` |

For USB-connected devices, enable port forwarding.

```sh
adb reverse tcp:3000 tcp:3000
```

Alternatively, specify the server URL at build time.

```sh
flutter run --dart-define=SERVER_URL=https://school.example.com
```

The application automatically appends `/api/app` to the server URL.

## Application Workflow

1. Sign in using the registered teacher email.
2. Enter the six-digit verification code.
3. Synchronize assigned classes and students.
4. Configure an answer sheet template for offline scanning.
5. Create an exam and specify full marks.
6. Scan answer sheets using the camera or gallery.
7. Review uncertain results and correct flagged marks.
8. Synchronize results or export them as Excel or CSV.

## Offline Support

Teacher Sathi supports on-device digit recognition and OCR using a configured reference sheet. When internet connectivity is unavailable, scanned results are stored locally and synchronized when the connection returns.

Server-based recognition supports the dashboard's configured Gemini or Claude provider.

## Project Structure

```text
flutter/
├── android/           # Android configuration
├── assets/
│   ├── models/        # Machine learning models
│   └── sounds/        # Audio feedback
├── lib/
│   ├── core/          # Theme, settings and shared components
│   ├── data/          # Database and synchronization
│   ├── features/      # Application screens and controllers
│   ├── services/      # OCR, scanning, API and export services
│   └── main.dart      # Application entry point
├── test/              # Application tests
└── pubspec.yaml       # Dependencies and configuration
```

## Testing

```sh
flutter analyze
sh tool/test.sh
```

Run backend tests separately.

```sh
cd ../nextjs
npm test
```

Camera capture, native OCR and digit recognition require additional testing on a physical Android device.

## Build APK

```sh
flutter build apk --debug
```

The generated APK is available at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## Related Resources

- [Next.js Dashboard](../nextjs)
- [Mobile API Routes](../nextjs/app/api/app)
- [Environment Configuration](../nextjs/.env.example)

---

**Teacher Sathi** — Simplifying answer sheet evaluation and marks management for teachers.