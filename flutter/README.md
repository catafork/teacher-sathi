# Teacher Sathi

A teacher puts the phone face down on a stand and slides checked answer sheets under it. The app beeps and says "Roll 12, Sita Sharma, 17" and saves the marks. Scanning works offline; the marks go to the school's dashboard when the phone is online, and can also be exported as Excel or CSV.

The school admin sets everything up on the dashboard: classes, students, teachers and their subjects. Teachers get an email invite and log in to the app with a 6-digit code.

| Folder | What it is |
|---|---|
| [app/](app/) | The Android app (Flutter): login, scanning, marks reader, storage, sync, export |
| [ml/digit_model/](ml/digit_model/) | The handwritten-digit model and the reference reader in Python |
| [dashboard/](dashboard/) | School dashboard and server (Next.js, Postgres): the admin creates classes and students, invites teachers by email, and sees results |

Each folder has its own README with commands and current accuracy.
