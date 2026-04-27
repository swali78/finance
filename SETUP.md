# FinFlow Setup & Development Guide

## Prerequisites

### Backend
- Node.js 20+ 
- MongoDB (local or Atlas connection string)

### iOS
- Xcode 15+ (with iOS 17+ SDK)
- iPhone 15+ simulator (or physical device with iOS 17+)

---

## Backend Setup

### 1. Install dependencies and configure

```bash
cd server
cp .env.example .env
npm install
```

### 2. Configure `.env`

Update `.env` with your values:

```
PORT=4000
NODE_ENV=development
MONGO_URI=mongodb://127.0.0.1:27017/finflow     # local MongoDB
JWT_SECRET=your-secret-key-here
JWT_EXPIRES_IN=7d
ALLOWED_ORIGINS=http://localhost:3000
```

For MongoDB:
- **Local**: Ensure MongoDB is running (`mongod` or `brew services start mongodb-community`)
- **Atlas**: Use connection string from MongoDB Atlas dashboard

### 3. Start the server

```bash
npm run dev
```

The server will start on `http://localhost:4000` and log:
```
[finflow] listening on http://localhost:4000
```

### 4. Seed demo data (optional)

In a new terminal:

```bash
npm run seed
```

This creates a demo account:
- **Email**: `demo@finflow.app`
- **Password**: `demo1234`

---

## iOS Setup

### 1. Generate Xcode project (one-time)

The project uses XcodeGen to generate the Xcode project from `project.yml`.

**Option A: Using Homebrew (recommended)**
```bash
cd ios
brew install xcodegen
xcodegen generate
```

**Option B: Manual (if Homebrew unavailable)**
You can manually create the project structure in Xcode by:
1. Opening Xcode
2. File → New → Project
3. Choose "App" template
4. Set Product Name to "FinFlow"
5. Language: Swift
6. Add the source files from `FinFlow/` folder

### 2. Open in Xcode

```bash
open FinFlow.xcodeproj
```

### 3. Run the app

1. Select **iPhone 15 Pro** (or newer) simulator from the device picker
2. Press `⌘R` or click the Play button

The app will:
- Attempt to connect to `http://localhost:4000`
- Show the login/signup screen
- Handle offline mode gracefully (shows cached data if server unavailable)

---

## Verification Checklist

### Backend

- [ ] MongoDB is running
- [ ] `npm install` completed without errors
- [ ] `npm run build` produces `dist/` directory
- [ ] `npm run dev` starts server on port 4000
- [ ] Visiting `http://localhost:4000/` in browser doesn't error (404 is OK)
- [ ] `npm run seed` creates demo account

### iOS

- [ ] `xcodegen generate` creates `FinFlow.xcodeproj`
- [ ] Xcode opens the project without errors
- [ ] iOS 17+ simulator is selected
- [ ] `⌘R` builds and launches the app
- [ ] App starts without crashes
- [ ] Signup/login screens appear

### End-to-End

- [ ] Server running on port 4000
- [ ] iOS app running in simulator
- [ ] Sign up with new account (or use `demo@finflow.app`)
- [ ] Dashboard loads with zero transactions
- [ ] Create a transaction via the **+** button
- [ ] Ledger shows the new transaction
- [ ] Transaction appears in Analytics view

---

## Development Workflow

### Making Backend Changes

1. Edit files in `server/src/`
2. Changes auto-reload via `tsx watch` in `npm run dev`
3. Check terminal for any errors

### Making iOS Changes

1. Edit `.swift` files in `ios/FinFlow/`
2. Xcode automatically detects changes
3. Press `⌘R` to rebuild and run
4. If Xcode doesn't find files, try `⌘K` (clean) then `⌘B` (build)

### Common Issues

**"App cannot connect to server"**
- Ensure backend is running: `npm run dev` in `server/` directory
- Check `AppEnvironment.swift` points to correct URL (`http://localhost:4000`)
- Simulator can access `localhost` via hostname; if issues persist, try `10.0.2.2` (Android emulator) or your Mac's local IP

**"MongoDB connection failed"**
- Start MongoDB: `mongod` or `brew services start mongodb-community`
- Check `MONGO_URI` in `.env` matches your setup

**"Xcode: file not found"**
- Run `xcodegen generate` again
- If persists, delete `FinFlow.xcodeproj` and regenerate

---

## Useful Commands

### Backend

```bash
npm run dev           # Watch mode (development)
npm run build         # Compile TypeScript
npm start             # Run compiled code
npm test              # Run tests (requires MongoDB)
npm run seed          # Seed demo data
```

### iOS

```
⌘R   Build and run in simulator
⌘K   Clean build folder
⌘B   Build
⌘.   Stop running app
```

---

## Project Structure

```
finflow/
├── server/              # Node.js backend
│   ├── src/
│   │   ├── app.ts              # Express app setup
│   │   ├── server.ts           # Entry point
│   │   ├── models/             # Mongoose schemas
│   │   ├── modules/            # Route handlers (auth, transactions, etc.)
│   │   ├── services/           # Business logic
│   │   ├── middleware/         # Auth, validation, error handling
│   │   └── config/             # Database, environment
│   ├── .env.example            # Environment template
│   ├── package.json
│   └── tsconfig.json
│
├── ios/                 # SwiftUI app
│   ├── FinFlow/
│   │   ├── FinFlowApp.swift    # @main entry point
│   │   ├── AppEnvironment.swift # DI container
│   │   ├── Core/               # Networking, Auth, Theme, Persistence
│   │   ├── Features/           # Screens (Dashboard, Ledger, Settings, etc.)
│   │   ├── Components/         # Reusable UI
│   │   ├── Models/             # Codable DTOs
│   │   ├── Services/           # DataStore
│   │   └── Resources/          # Assets, Info.plist
│   ├── project.yml             # XcodeGen configuration
│   └── FinFlow.xcodeproj       # (generated)
│
├── README.md           # Quick reference
└── SETUP.md            # This file
```

---

## Next Steps

- **Customize base URL**: Update `localhost:4000` in `ios/FinFlow/AppEnvironment.swift` for production
- **Add tests**: Implement Jest/Vitest tests for backend modules
- **Deploy**: Package iOS app for TestFlight / App Store; host backend on AWS/Vercel/Fly
- **Add features**: More insights, expense splitting, multi-currency conversion, bank integrations

---

## Support

For issues, check:
1. Server logs: Terminal running `npm run dev`
2. Xcode console: `⌘⇧C` in Xcode
3. Network requests: Use Safari Web Inspector or Xcode Network debugger
4. MongoDB: `mongosh` to inspect database directly
