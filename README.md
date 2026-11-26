# طاقة بوعي | TAKA WAI

Smarter Consumption. Better Future.

Arabic-first (RTL) Flutter app that estimates household electricity use, shows where it goes, and suggests ways to save. All numbers are **estimates from the devices you register**. The app does not read an electricity meter.

## Features
- Dashboard: daily/monthly use, estimated cost, device count, monthly target progress, recommendation preview, charts.
- Energy calculator: add/edit/delete devices (watts, hours, days, quantity, optional custom tariff), live results, quick calculator.
  `Monthly kWh = (W x hours x days x qty) / 1000`, `Cost = kWh x tariff`.
- Tariff is never hardcoded: flat price or progressive tiers, entered by the user in Settings.
- Rule-based analysis engine (no machine learning, no AI claims): top consumers, over-target and high-use alerts, per-device saving estimates. `AnalysisProvider` is the seam for a future ML engine.
- Recommendations with priority, explanation, related device, estimated kWh and money savings, practical action.
- Reports: daily, weekly, monthly, annual views, device comparison, trend from daily snapshots, CSV and PDF export (Arabic PDF supported).
- Challenges and rewards: daily/weekly/monthly, points, badges, history, persisted.
- Energy Academy: 5 lessons, auto-scored quizzes, progress.
- Settings: profile, language (AR/EN), theme, tariff, target, demo mode (clearly labelled), data deletion, privacy, about.
- Offline-first: everything is stored locally (Hive). Guest mode needs no account.
- Login: Firebase Authentication (email + password, free Spark plan) with email verification and password reset.

## Not included (yet)
- Push/local notifications (no notification feature is shown).
- Cloud sync of devices (only sign-in uses Firebase today).

## Architecture
`lib/core` (theme, l10n, widgets, services) and `lib/features/<feature>/{data,domain,presentation}`. State: Riverpod. Storage: Hive (JSON maps). Charts: fl_chart. PDF: pdf. Sharing: share_plus.

## Firebase configuration (no keys in source)
Pass the public app identifiers at build time:
```
flutter build apk --release \
  --dart-define=FB_API_KEY=... --dart-define=FB_APP_ID=... \
  --dart-define=FB_PROJECT_ID=... --dart-define=FB_SENDER_ID=...
```
CI reads them from GitHub Actions secrets of the same names. Without them the app runs in guest mode and says login is not configured.

## Develop
```
flutter pub get
flutter analyze
flutter test
flutter run
```
Built and tested with Flutter 3.50.1 (see `.github/workflows/build.yml`).

## Fonts and licences
Tajawal and Amiri fonts (SIL Open Font License). Icon and brand mark are original, drawn for this project.
