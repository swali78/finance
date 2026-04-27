# 🚀 FinFlow Quick Start

Everything is ready to run! Follow these steps to get FinFlow up and running.

## Prerequisites Checklist

Before starting, make sure you have:

- ✅ **Node.js 20+** — Check: `node -v`
- ⚠️  **MongoDB** — Check: `mongod --version`
  - If not installed:
    - **macOS**: `brew install mongodb-community`
    - **Linux**: `sudo apt-get install mongodb`
    - **Or use MongoDB Atlas** (cloud): Get connection string from https://www.mongodb.com/cloud/atlas
- ✅ **Xcode 15+** — Check: `xcode-select -p` (should be `/Applications/Xcode.app/...`)
- ✅ **All dependencies installed** — Already done ✓

---

## Step 1: Start MongoDB

Choose one option:

### Option A: Local MongoDB (recommended for development)

```bash
# macOS (if using Homebrew)
brew services start mongodb-community

# Linux
sudo systemctl start mongod

# Or manually
mongod --dbpath /path/to/data
```

Verify it's running:
```bash
mongosh  # if you have mongosh installed
# or
mongo    # older versions
```

### Option B: MongoDB Atlas (cloud)

1. Create account at https://www.mongodb.com/cloud/atlas
2. Create a free cluster
3. Get connection string (looks like: `mongodb+srv://user:pass@cluster.mongodb.net/finflow`)
4. Update `.env` in `server/` folder:
   ```
   MONGO_URI=mongodb+srv://user:pass@cluster.mongodb.net/finflow
   ```

---

## Step 2: Start the Backend Server

Open a **new terminal** and run:

```bash
cd /Users/muhammadswalih/Desktop/codes/finflow/server
npm run dev
```

You should see:
```
[finflow] listening on http://localhost:4000
```

**Leave this terminal running** — your backend is now live! ✨

---

## Step 3: Seed Demo Data (Optional)

In a **new terminal**, run:

```bash
cd /Users/muhammadswalih/Desktop/codes/finflow/server
npm run seed
```

This creates:
- **Email**: `demo@finflow.app`
- **Password**: `demo1234`

Plus sample transactions and categories to explore.

---

## Step 4: Generate & Open iOS Project

In a **new terminal**, run:

```bash
cd /Users/muhammadswalih/Desktop/codes/finflow/ios
```

### Option A: Using XcodeGen (automated)

```bash
# Install XcodeGen (one-time)
brew install xcodegen

# Generate Xcode project
xcodegen generate

# Open in Xcode
open FinFlow.xcodeproj
```

### Option B: Manual Xcode Project

If XcodeGen isn't available:
1. Open Xcode
2. `File` → `New` → `Project`
3. Choose "App" template
4. Set Product Name to "FinFlow"
5. Language: Swift
6. Save to `ios/FinFlow.xcodeproj`
7. Manually add source files from `ios/FinFlow/` to the Xcode project

---

## Step 5: Run iOS App in Simulator

In Xcode:

1. **Select Simulator**: Device dropdown → "iPhone 15 Pro" (or newer running iOS 17+)
2. **Build & Run**: Press `⌘R` or click the Play button
3. **Wait**: App will compile (first run takes ~30 seconds)

You should see the FinFlow login screen! 🎉

---

## Step 6: Test the App

### With Demo Account

1. **Login**: Use `demo@finflow.app` / `demo1234`
2. **Dashboard**: See zero balance (no transactions yet)
3. **Add Transaction**: Tap `+` tab → Create an expense
4. **Ledger**: See your transaction listed
5. **Analytics**: Check spending overview
6. **Settings**: Explore preferences

### With New Account

1. **Signup**: Create new email/password
2. **Auto-seeded Categories**: App creates default expense categories
3. **Create Transaction**: Tap `+` → Add expense/income
4. **Verify**: Check it appears in Ledger

---

## Architecture Overview

### Backend Flow

```
┌─────────────────┐
│   iOS App       │
│   (SwiftUI)     │
└────────┬────────┘
         │ HTTPS/HTTP
         ▼
┌─────────────────┐
│  API Server     │
│  (Node/Express) │ ◄── localhost:4000
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│    MongoDB      │ ◄── mongodb://127.0.0.1:27017
│   (Database)    │
└─────────────────┘
```

### Data Flow

```
User Action
    ▼
SwiftUI View
    ▼
ViewModel (DataStore/AuthStore)
    ▼
APIClient (async/await)
    ▼
Backend Express Router
    ▼
Controller → Service → Mongoose Model
    ▼
MongoDB
    ▼
JSON Response
    ▼
Cache in SwiftData
    ▼
UI Update
```

---

## Troubleshooting

### "Cannot connect to server"

**Problem**: App shows error trying to reach localhost:4000

**Solutions**:
1. **Verify backend is running**: Terminal should show `[finflow] listening on http://localhost:4000`
2. **Check URL**: Open `ios/FinFlow/AppEnvironment.swift`, verify it says `http://localhost:4000`
3. **Try device IP**: If using physical device, change `localhost` to your Mac's IP (e.g., `192.168.1.100`)
4. **Check firewall**: macOS may block connections; allow in System Settings → Network → Firewall

### "MongoDB connection failed"

**Problem**: Backend shows error connecting to MongoDB

**Solutions**:
1. **Start MongoDB**: Run `mongod` or `brew services start mongodb-community`
2. **Check URI**: Verify `MONGO_URI` in `server/.env` matches your setup
3. **Use Atlas**: If local MongoDB won't install, use MongoDB Atlas cloud

### "Xcode: file not found"

**Problem**: Xcode can't find Swift files

**Solutions**:
1. **Regenerate project**: `xcodegen generate`
2. **Clean Xcode**: Press `⌘K` (clean build folder)
3. **Restart Xcode**: Quit and reopen

### "Build fails with type errors"

**Problem**: Swift compilation errors about types

**Solutions**:
1. **Clean build**: `⌘K` then `⌘B`
2. **Reset package cache**: `Cmd` → `Preferences` → `Locations` → Click arrow for Derived Data
4. **Regenerate project**: Delete `FinFlow.xcodeproj`, run `xcodegen generate`

---

## What's Next?

### Create Transactions
- **+** button on any screen → Select amount, category, date → **EXECUTE ENTRY**

### Set Budgets
- **Settings** → **BUDGETS** → Tap a category → Set monthly limit

### Create Goals
- **Settings** → **SAVINGS GOALS** → **+** → Set target & optional date

### Recurring Transactions
- **Settings** → **RECURRING ENTRIES** → **+** → Create monthly/weekly/daily entry

### Export Data
- **Settings** → **EXPORT LEDGER · CSV** → Save transactions

### Dark Mode & Biometrics
- **Settings** → Toggle **Biometric Authentication** (Face ID)
- **Settings** → Toggle **Haptic Feedback** for tactile feedback

---

## Terminal Windows You Should Have Open

By the end, you should have **2 terminal windows**:

```
Terminal 1: Backend Server
├─ cd server
└─ npm run dev
   ✓ Shows: [finflow] listening on http://localhost:4000

Terminal 2 (optional): Seed/dev commands
└─ Use for: npm run seed, npm test, etc.
```

**Plus Xcode** running the iOS simulator.

---

## Files to Know

- **Backend config**: `server/.env`
- **API routes**: `server/src/app.ts`
- **iOS entry point**: `ios/FinFlow/FinFlowApp.swift`
- **iOS API base URL**: `ios/FinFlow/AppEnvironment.swift`
- **iOS theme**: `ios/FinFlow/Core/Theme/Theme.swift`

---

## How to Stop Everything

```bash
# Backend: Press Ctrl+C in terminal running npm run dev
# MongoDB: brew services stop mongodb-community  (or kill the mongod process)
# iOS: Press Cmd+. or stop in Xcode
```

---

## Success Criteria

✅ All complete when:

1. Backend terminal shows: `[finflow] listening on http://localhost:4000`
2. iOS simulator shows the FinFlow login screen
3. You can signup with email/password
4. Dashboard loads (shows $0 balance initially)
5. You can create a transaction
6. Transaction appears in Ledger

---

## Resources

- **API Documentation**: See `server/src/modules/*/` for endpoint details
- **Design**: See Figma at https://www.figma.com/design/SQlO5X9yKqTYgJE5hJaHTm/finflow
- **Setup Details**: See `SETUP.md` for step-by-step guide
- **Project Status**: See `STATUS.md` for what's implemented
- **Verification**: Run `bash VERIFY.sh` to check everything is in place

---

**You're all set! Happy coding! 🎉**
