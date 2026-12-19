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

New installs connect to [the hosted dashboard](https://www.teachersathi.xyz) by default.
The app also maps a saved `https://teachersathi.xyz` address to the `www` domain
so login and sync requests go directly to the API.
To use a local backend or a different school, select **School server** on the
login screen. An address saved on the phone takes precedence over the build default.

| Environment | Server URL |
|---|---|
| Android emulator | `http://10.0.2.2:3000` |
| Physical Android device over USB | `http://127.0.0.1:3000` |
| Hosted dashboard (default) | `https://www.teachersathi.xyz` |

For USB-connected devices, enable port forwarding.

```sh
adb reverse tcp:3000 tcp:3000
```

Alternatively, specify the server URL at build time.

```sh
flutter run --dart-define=SERVER_URL=http://10.0.2.2:3000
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

## Build an Android APK

For local development, run the debug build.

```sh
flutter build apk --debug
```

The debug APK is saved under `build/app/outputs/flutter-apk/app-debug.apk`.

For the [dashboard download](https://teacher-sathi.vercel.app/download), bump
the build number in `pubspec.yaml` and use the same signing key as the installed
app. The current test releases use the original builder's Android debug key.

```sh
flutter build apk --release --target-platform android-arm64,android-x64
cp build/app/outputs/flutter-apk/app-release.apk ../nextjs/public/download/teacher-sathi.apk
```

The APK is excluded from Git. Include it when deploying the `nextjs` directory
with the Vercel CLI. Sync pending marks before switching school servers.

## Related Resources

- [Next.js Dashboard](../nextjs)
- [Mobile API Routes](../nextjs/app/api/app)
- [Environment Configuration](../nextjs/.env.example)

---

**Teacher Sathi** — Simplifying answer sheet evaluation and marks management for teachers.
