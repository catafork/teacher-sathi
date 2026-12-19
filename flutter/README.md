# Teacher Sathi for Android

The Flutter app connects to the [Next.js dashboard](../nextjs) through its [mobile routes](../nextjs/app/api/app). A teacher signs in with an emailed code, downloads assigned classes, scans answer sheets, reviews uncertain results, and exports Excel or CSV.

## Start the local dashboard

Run these commands from the Flutter directory. The first setup uses Node.js, npm and the dashboard's [environment example](../nextjs/.env.example).

```sh
cd ../nextjs
npm ci --legacy-peer-deps
cp -n .env.example .env.local
openssl rand -hex 32
```

Set `BETTER_AUTH_SECRET` in `.env.local` to the generated value. Add your dashboard admin email to `ADMIN_EMAILS`. Leave `DATABASE_URL` and `RESEND_API_KEY` empty to use local PGlite storage and print test emails in the Next.js terminal. Use synthetic student data for local testing.

```sh
npm run dev
```

Open [the dashboard](http://localhost:3000) and sign in as an admin. Create a class, add students with distinct roll numbers, and assign a teacher to the class and subject. An admin can also use the mobile app after receiving a teaching assignment.

## Connect the app

In another terminal, from the Flutter directory, run these commands with an Android emulator running.

```sh
flutter pub get
flutter run
```

| Target | School server |
| --- | --- |
| Android emulator, debug | Defaults to `http://10.0.2.2:3000` on the development computer. |
| Android phone over USB, debug | Run `adb reverse tcp:3000 tcp:3000` and enter `http://127.0.0.1:3000` on the login screen. |
| Hosted dashboard | Use the HTTPS origin, for example `https://school.example.com`. |

Tap **School server** on the login screen to change the address. The app adds `/api/app` automatically. Set a build default with `flutter run --dart-define=SERVER_URL=https://school.example.com`. A saved address takes precedence. HTTP is available in debug builds only. A release with no default asks for an HTTPS address at login.

Use the assigned teacher's email and enter the six-digit code. If local email delivery is disabled, the code appears in the dashboard terminal. After login, the phone syncs classes, exams, marks and answer sheet templates. When changing schools or accounts, finish Review and sync first. Confirming a switch removes the previous account's data from the phone after successful login.

## Scan and sync

Set up a reference sheet for each class to support on-device reading. Server reading uses the dashboard's configured Gemini or Claude provider. The phone can fall back to its local digit model and OCR when server reading is unavailable. Use **Review** to match unknown students and correct flagged marks. Marks can be whole or half points up to the exam total.

On refresh the client uses `GET /api/app/sync` when there are no changes. Uploads use `POST /api/app/sync` with at most 5,000 entries per list. The phone retries pending work on resume, on manual refresh and periodically while open.

## Verify

```sh
flutter analyze
sh tool/test.sh
flutter build apk --debug
(cd ../nextjs && npm test)
```

The host test script uses the dependencies cached by `flutter pub get`. It copies the app into a temporary directory and skips native OpenCV compilation there. Camera capture, native OCR and digit inference require separate device testing. The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.
