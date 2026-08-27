# Expense Manager

Personal daily expense tracker for iOS and Android. Adding a spend is a few taps.

v1 is a single-user app with a cream/teal UI that matches the signed-off wireframes. It does **not** ship generic Material 3 chrome.

## What v1 includes

1. **Welcome** — Continue with Google, Apple, or email. No guest mode.
2. **Email sign-in** — Email + password. No forgot-password screen.
3. **Create account** — Email + password only.
4. **Home** — Today / this week / this month totals, today’s activity, Recurring badge on auto-created rows, 4 tabs + raised center plus.
5. **Add expense** — ~70% sheet, amount first, custom keypad, category chips. Save is enabled only when amount **and** category are set.
6. **Expense detail** — Edit amount/category/date/note, Save, or Delete spend. Recurring-sourced rows show: editing or deleting this spend does not change the series.
7. **Budget** — Monthly overall remaining + per-category caps, over-budget flag. No rollovers, no weekly budgets.
8. **Insights** — This month by category + last 30 days trend. No custom date ranges.
9. **More** — Signed-in **provider** only (Google / Apple / Email). Currency is display-only with a lock: “Locked at signup. Display only.”
10. **Categories** — Seven defaults with spend counts, + Add category.
11. **Edit category** — Rename. Archive if spend count > 0; Delete only at 0 spends.
12. **Recurring** — Monthly or weekly series, + Add recurring.
13. **Edit series** — Name, amount, category, Monthly/Weekly, next date, Save, Stop series (`isActive=false`; past expenses stay).

Out of v1: receipt photos, family sharing, custom analytics/date ranges, currency switcher, push, forgot-password, guest mode.

## Stack

- Flutter (iOS + Android)
- Firebase Auth: email/password, Google, Apple
- Cloud Firestore as source of truth
- Riverpod
- Money stored as **integer minor units** (cents, poisha, etc.)
- Currency **locked from the device locale at signup** — the ৳ / BDT in mocks is layout only and is not hardcoded

## Run it

```bash
flutter pub get
flutter run
```

Firebase must be configured before auth works (see below). `flutter analyze` should be clean with the placeholder config.

## Firebase setup

This repo ships **placeholder** `lib/firebase_options.dart`. Replace it with a real Firebase project before signing in.

### 1. Create a Firebase project

1. [Firebase console](https://console.firebase.google.com/) → add iOS (`com.evanemran.expenseManager`) and Android (`com.evanemran.expense_manager`).
2. Enable **Authentication** providers: Email/Password, Google, Apple.
3. Create a **Cloud Firestore** database and publish `firestore.rules` from this repo.

### 2. FlutterFire

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

That regenerates `lib/firebase_options.dart` and (optionally) platform config files.

### 3. Android SHA-1 (Google Sign-In)

Google Sign-In on Android requires the debug/release SHA-1 in the Firebase Android app:

```bash
cd android
./gradlew signingReport
```

Add the SHA-1 (and SHA-256) in Firebase → Project settings → Your Android app, then download a fresh `google-services.json` if you use the Google Services plugin.

### 4. Apple Sign In

- Apple Developer → enable **Sign in with Apple** for the iOS App ID.
- Xcode → Runner target → Signing & Capabilities → add **Sign in with Apple**.
  `ios/Runner/Runner.entitlements` is already in the repo; wire it in Xcode if the capability does not attach automatically.
- Firebase Auth → Apple provider: enable. For Android Apple sign-in, also configure a Services ID and the return URL from the Firebase console instructions.
- iOS Google Sign-In: after `flutterfire configure`, add the `REVERSED_CLIENT_ID` URL scheme to `ios/Runner/Info.plist` (`GIDClientID` / `CFBundleURLTypes`).

## Firestore model

```
users/{uid}
  email, displayName, photoUrl, currency, authProvider, timestamps

users/{uid}/categories/{id}
  name, color, icon, sortOrder, isArchived, isDefault
  Seed: Food, Transport, Shopping, Bills, Health, Fun, Other

users/{uid}/expenses/{id}
  amount (int minor units), currency, categoryId, note?, date,
  source: manual | recurring, recurringSeriesId?

users/{uid}/budgets/{yyyy-MM}
  overallCap, categoryCaps { categoryId: int }

users/{uid}/recurring/{id}
  name, amount, categoryId, frequency: weekly | monthly,
  nextDate, isActive
```

Rules: a signed-in user can read/write only `users/{theirUid}/**`. See `firestore.rules`.

## Recurring catch-up

On app open (after auth), active series with `nextDate` on or before today create expenses **idempotently**. The expense document id is `{seriesId}_{yyyy-MM-dd}`, so the same due date is never double-created.

Catch-up uses a create-if-missing transaction, so a later catch-up will not overwrite a spend the user already edited. Editing or deleting a Home row from a series does **not** rewrite the series. Home shows a Recurring badge; there is no push notification.

Stop series sets `isActive=false`. Past expenses stay.

## Currency

At first profile create, `currency` is taken from the device locale (`NumberFormat.simpleCurrency`) and stored on `users/{uid}`. The More hub shows the ISO code with a lock. There is no switcher in v1.

## Tests

```bash
flutter analyze
flutter test
```
