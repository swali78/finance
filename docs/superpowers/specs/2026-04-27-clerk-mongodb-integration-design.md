# FinFlow: Clerk + MongoDB Real Backend Integration

**Date:** 2026-04-27  
**Status:** Approved  
**Approach:** Clerk JWT via `@clerk/express` middleware (Approach A)

---

## 1. Goals

- Replace custom HS256 JWT auth with Clerk on both backend and iOS
- Remove all demo/mock data paths
- Add `/api` prefix to all backend routes
- Keep existing custom login/signup UI; wire headless Clerk Swift API underneath
- All data scoped by `clerkUserId` in MongoDB; no user can access another's data

---

## 2. Architecture

```
iOS App (SwiftUI + ClerkSDK via SPM)
  └── AuthStore          — wraps Clerk.shared session observation
  └── APIClient (actor)  — calls Clerk.shared.session?.getToken() per request
        │  Authorization: Bearer <clerk_jwt>
        ▼
Node.js/Express (port 4000)
  └── clerkMiddleware()   — validates JWT against Clerk JWKS (auto-cached)
  └── requireAuth()       — rejects if no session; sets req.auth.userId
  └── userBootstrap()     — upserts MongoDB User on first hit per clerkUserId
        ▼
MongoDB Atlas
  └── User         { clerkUserId: string }
  └── Transaction  { userId: clerkUserId, ... }
  └── Category     { userId: clerkUserId, ... }
  └── Budget, Goal, RecurringRule — unchanged structure, userId field unchanged
```

---

## 3. Auth Flows

### Login
1. User enters email + password in existing `LoginView`
2. `AuthStore.login()` calls `Clerk.shared.client.signIn.create(strategy: .identifier(email, password: password))`
3. Clerk issues session; `AuthStore` observes `Clerk.shared.$client` change
4. `state` flips to `.authenticated(clerkUser)`

### Signup
1. User enters name + email + password in existing `SignupView`
2. `AuthStore.signup()` calls `Clerk.shared.client.signUp.create(emailAddress:password:)` then updates name via `.update(...)`
3. Session created; `AuthStore` observes change

### Per-Request Token
- `APIClient.freshToken()` calls `Clerk.shared.session?.getToken()` on every request
- Clerk returns a cached valid JWT or silently refreshes it
- No manual Keychain management needed

### Logout
- `AuthStore.logout()` calls `Clerk.shared.signOut()`
- `state` flips to `.unauthenticated`
- UI shows `AuthShellView`

### First API Call (User Bootstrapping)
- `userBootstrap` middleware runs after `requireAuth` on all protected routes
- `User.findOneAndUpdate({ clerkUserId: req.auth.userId }, { $setOnInsert: { clerkUserId } }, { upsert: true })`
- Idempotent; no dedicated endpoint; no extra round-trip

---

## 4. Backend Changes

### New dependencies
- Add: `@clerk/express`
- Remove: `jsonwebtoken`, `bcryptjs`

### Environment variables
```
# Add
CLERK_PUBLISHABLE_KEY=pk_test_Y2xhc3NpYy10ZXJyYXBpbi01MC5jbGVyay5hY2NvdW50cy5kZXYk
CLERK_SECRET_KEY=sk_test_dwsekT15NXJS9dCgPxAQ7TrXRPBLlbjI8sPQC2oewe

# Remove
JWT_SECRET
JWT_EXPIRES_IN
```

### `src/config/env.ts`
- Add `CLERK_PUBLISHABLE_KEY` and `CLERK_SECRET_KEY` to Zod schema
- Remove `JWT_SECRET` and `JWT_EXPIRES_IN`

### `src/app.ts`
- Add `clerkMiddleware()` globally before all routes
- Mount all route modules under `/api` prefix:
  - `/api/me` (user prefs), `/api/transactions`, `/api/categories`, `/api/budgets`, `/api/goals`, `/api/recurring`, `/api/insights`, `/api/export`

### `src/middleware/auth.ts`
- Replace custom `verifyJwt` call with `@clerk/express` `requireAuth()`
- Add `userBootstrap` middleware (upsert User record)
- Update `Request` augmentation: `req.auth.userId` replaces `req.user!.userId`

### `src/models/User.ts`
- Keep `clerkUserId` (unique, indexed) as the primary key
- Retain app-level preference fields: `baseCurrency`, `taxJurisdiction`, `preferences` (biometricEnabled, hapticsEnabled, etc.)
- Remove: `email`, `passwordHash`, `name` — these come from Clerk
- Structure: `{ clerkUserId, baseCurrency, taxJurisdiction, preferences }`

### `src/modules/auth/` — trimmed, not deleted
- Delete: `auth.controller.ts` (signup/login logic), `auth.validators.ts` (signup/login schemas)
- Keep and rewrite: `auth.routes.ts` — only two routes remain:
  - `GET /api/me` — fetch MongoDB User prefs (clerkUserId, baseCurrency, taxJurisdiction, preferences)
  - `PATCH /api/me` — update those prefs
- New `auth.controller.ts` (slim): `getMe` and `updateMe` using `req.auth.userId`

### Files deleted
- `src/utils/jwt.ts`
- `src/utils/password.ts`

### Controllers (mechanical)
- All `req.user!.userId` → `req.auth.userId!` across:
  - `transactions.controller.ts`
  - `categories.controller.ts`
  - `budgets.controller.ts`
  - `goals.controller.ts`
  - `recurring.controller.ts`
  - `insights.controller.ts`
  - `export.routes.ts`

---

## 5. iOS Changes

### New SPM dependency
- Package URL: `https://github.com/clerk/clerk-ios`
- Product: `ClerkSDK`
- Minimum iOS: 17

### `AppEnvironment.swift`
- Add `Clerk.shared.configure(publishableKey: AppConfig.clerkPublishableKey)` in `init()`
- `AuthStore` no longer takes `api:` parameter

### `Core/Auth/AuthStore.swift` — rewritten
- Observe `Clerk.shared.$client` (Combine publisher) to drive `state`
- `login()` → `Clerk.shared.client.signIn.create(strategy: .identifier(email, password:))`
- `signup()` → `Clerk.shared.client.signUp.create(emailAddress:password:)` + `.update(firstName:)`
- `logout()` → `Clerk.shared.signOut()`
- `currentUser` mapped from `Clerk.User` (firstName + lastName → name, primaryEmailAddress → email)
- Remove: `loginDemo()`, `bootstrap()` calling `/auth/me`, `setToken()`, `refreshProfile()`

### `Core/Networking/APIClient.swift`
- Replace `private var token: String?` + `KeychainStore` reads with `freshToken()` async method:
  ```swift
  private func freshToken() async throws -> String {
      guard let token = try await Clerk.shared.session?.getToken() else {
          throw APIError.unauthenticated
      }
      return token
  }
  ```
- `setToken(_:)` deleted; `init` no longer loads from Keychain
- All request methods call `freshToken()` to get the bearer value

### `Core/Auth/KeychainStore.swift`
- Deleted entirely (Clerk manages session persistence)

### `Core/Networking/AppConfig.swift`
- `baseURL` for `.dev` changes to `http://localhost:4000/api`
- Add `static let clerkPublishableKey = "pk_test_Y2xhc3NpYy10ZXJyYXBpbi01MC5jbGVyay5hY2NvdW50cy5kZXYk"`

### `Services/DataStore.swift`
- Delete: `isDemo`, `nextDemoId`, `demoId()`, `seedDemo()`
- Delete every `if isDemo { ... }` branch — all code paths hit the live API
- ~200 lines removed; no logic changes to existing live-API paths

### `Features/Auth/AuthShellView.swift`
- Remove the "ENTER DEMO MODE" button and its `store.seedDemo(); auth.loginDemo()` action

### `Models/UserProfile`
- Assembled from two sources:
  - **Clerk:** `id` (= `user.id`), `email` (= `primaryEmailAddress?.emailAddress`), `name` (= `firstName + lastName`)
  - **MongoDB `/api/me`:** `baseCurrency`, `taxJurisdiction`, `preferences`
- `AuthStore.bootstrap()` fetches `/api/me` after Clerk session is active to hydrate the full `UserProfile`
- `AuthStore.updateProfile()` calls `PATCH /api/me` to persist preference changes

---

## 6. Data Model

### MongoDB `User`
```ts
{
  clerkUserId: string        // unique, indexed — maps to Clerk sub
  baseCurrency: string       // default "USD"
  taxJurisdiction: string    // default "US"
  preferences: {
    biometricEnabled: boolean
    hapticsEnabled: boolean
    refreshIntervalMinutes: number
    darkModeEnabled: boolean
    notificationsEnabled: boolean
  }
}
```

### MongoDB `Transaction` (unchanged except userId meaning)
```ts
{
  _id, userId (= clerkUserId), amount, type, categoryId,
  note, date, accountId, tags, currency, exchangeRate, createdAt, updatedAt
}
```

### MongoDB `Category` (unchanged except userId meaning)
```ts
{
  _id, userId (= clerkUserId), name, icon, kind, isSystem, archived
}
```

---

## 7. Environment Variables (final .env)

```
PORT=4000
NODE_ENV=development
MONGO_URI=mongodb+srv://...
ALLOWED_ORIGINS=http://localhost:3000,http://localhost:3001
CLERK_PUBLISHABLE_KEY=pk_test_Y2xhc3NpYy10ZXJyYXBpbi01MC5jbGVyay5hY2NvdW50cy5kZXYk
CLERK_SECRET_KEY=sk_test_dwsekT15NXJS9dCgPxAQ7TrXRPBLlbjI8sPQC2oewe
```

---

## 8. Running the Project

### Backend
```bash
cd server
npm install
# ensure .env has CLERK_SECRET_KEY and CLERK_PUBLISHABLE_KEY
npm run dev       # tsx watch src/server.ts — port 4000
```

### iOS
1. Open `ios/FinFlow.xcodeproj` in Xcode
2. File → Add Package Dependencies → `https://github.com/clerk/clerk-ios`
3. Select `ClerkSDK` product, add to `FinFlow` target
4. `Cmd+R` to build and run on simulator

---

## 9. What Is NOT Changed

- All controller business logic (transactions, categories, budgets, goals, recurring, insights)
- MongoDB schemas for Transaction, Category, Budget, Goal, RecurringRule
- `DataStore` live-API fetch/create/update/delete paths
- All UI views except `AuthShellView` (demo button removed) and `AuthStore` internals
- SwiftData offline caching (`LocalStore`)
- `ToastManager`, theming, component library
