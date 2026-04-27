# FinFlow

Native iOS expense & income tracker (SwiftUI) with a Node.js / Express / MongoDB backend.

Monochrome, editorial design inspired by the Figma at
`https://www.figma.com/design/SQlO5X9yKqTYgJE5hJaHTm/finflow`.

## Repo layout

```
finflow/
├── server/   # Node 20 + TypeScript + Express + MongoDB
└── ios/      # SwiftUI app (iOS 17+, Xcode 15+)
```

## Run the backend

```bash
cd server
cp .env.example .env       # fill MONGO_URI + JWT_SECRET (defaults shown are sufficient for local dev)
npm install
npm run dev                # starts on http://localhost:4000
```

Useful scripts:

- `npm run build` — compile TS to `dist/`
- `npm start` — run compiled output
- `npm test` — supertest integration tests (requires a reachable Mongo)
- `npm run seed` — seed a demo account (`demo@finflow.app` / `demo1234`)

## Run the iOS app

Requires Xcode 15+ and iOS 17+ simulator.

```bash
cd ios
brew install xcodegen       # one-time
xcodegen generate           # produces FinFlow.xcodeproj from project.yml
open FinFlow.xcodeproj
```

In Xcode:

1. Select an **iPhone 15** (or newer) simulator running iOS 17+.
2. `⌘R` to build and run.
3. The app automatically points at `http://localhost:4000` (see
   `ios/FinFlow/AppEnvironment.swift`). `Info.plist` already allows
   cleartext HTTP traffic to `localhost` for development. Make sure the backend server is running before launching the app.

## Features

- Email/password auth with JWT (stored in Keychain).
- Dashboard with balance, monthly income/expense, savings, spending
  velocity sparkline, savings rate, next milestone, recent activity.
- Balance detail with 30-day income-vs-expense line chart and report
  export.
- Ledger grouped by day with search and filter (date range, category,
  type).
- Add / edit / delete transactions with category chips.
- Analytics: 6-month cash flow, allocation %, anomaly detection,
  capital-reserve progress ring.
- **Budgets**: per-category monthly limits with spent-vs-limit status.
- **Savings goals** with contribute action.
- **Recurring transactions** materialized by an hourly cron.
- **Smart insights** (week-over-week deltas, category deltas,
  anomalies) computed server-side.
- CSV export of transactions (date-range filtered).
- Settings: currency, tax jurisdiction, biometric auth, haptics, data
  refresh interval, clear cache, sign out.
- Dark monochrome design — pure black background, serif display
  numerals, uppercase micro-labels, hairline dividers, elevated
  center-button tab bar.
