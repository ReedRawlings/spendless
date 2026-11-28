# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.
Studio-wide rules (approvals, health-claim wording, brand voice) live in `../../CLAUDE.md`. Read that too. Status, blockers and next-version plan live in `ROADMAP.md`.

> **2026-11-27: this repo now builds Unshop**, a NEW App Store app (new record, new bundle IDs, new App Group, new products), not an update to the live SpendLess app. Unshop users start with empty data, so there is no migration from SpendLess. The live SpendLess listing still exists; the code that last shipped to it is in git history on `main` (no release tag).

## Project Overview

SpendLess is an iOS app that helps users overcome compulsive shopping by blocking shopping apps and providing behavioral interventions. It uses Apple's Screen Time APIs (Family Controls, Managed Settings, Device Activity) to shield apps and presents mindfulness-based interventions (breathing, HALT check, reflection) when users try to open a blocked app. Around that core: a 7-day "Waiting List" for wanted items, a "Graveyard" of resisted purchases, savings goals, NoBuy challenges, a learning library (swipe cards + calculators), a commitment letter, a home-screen widget and a Control Center "panic button".

**Target audience:** Women aged 22-45 dealing with impulse spending
**Design philosophy:** Warm and supportive, never clinical or punishing. Celebrations over punishment—make resisting purchases feel as rewarding as making them.
**Monetization:** Auto-renewing subscription via native StoreKit 2 (no RevenueCat/Superwall, despite older docs). A hard paywall is the last onboarding step (`SpendLessPaywallView`, no close button). Lapsed subscribers hit the same paywall full-screen (hard paywall) — see Gotchas.

## Store facts (Unshop, IDs confirmed by the owner 2026-11-27)

| Item | Value |
|------|-------|
| App Store name | Unshop: No Buy Blocker (home-screen name `Unshop`, `INFOPLIST_KEY_CFBundleDisplayName`) |
| Bundle ID | `Future-Selves.Unshop` (extensions: `.DeviceActivityMonitorExtension`, `.ShieldActionExtension`, `.ShieldConfigurationExtension`, `.PanicButtonWidget`) |
| Family Controls (Distribution) | Must be requested for the app and the three Screen Time extensions (not the widget) |
| App Group | `group.Future-Selves.Unshop` on all 5 targets |
| Team | `6N75SAQ2KX` |
| Version / build | `1.0` / `1` on every target |
| Min iOS | 18.6 on every target |
| Devices | App iPhone only (`TARGETED_DEVICE_FAMILY = 1`); extensions say `1,2` |
| Category | `public.app-category.lifestyle` |
| Swift | 5.0 language mode |
| Product IDs | `unshop_pro_monthly` ($2.99/month), `unshop_pro_annual` ($19.99/year), each with a 3-day free trial intro offer (owner decision 2026-11-28) — `AppConstants.ProductIdentifiers`. Prices and trial live in App Store Connect only; the paywall reads them from StoreKit. |
| URL scheme | `unshop://` (not registered in Info.plist; used internally by widgets and notifications) |
| Privacy/Terms URLs | `https://yourfutureself.is/privacy`, `https://yourfutureself.is/terms`; support `mailto:support@yourfutureself.is` (SettingsView; owner decision 2026-11-28, mailbox still to be created) |
| Targets / scheme / folders | Still named `SpendLess` (internal only; renaming targets is churn with no user-visible effect) |

Old SpendLess IDs (live app, do not reuse in this repo): `Future-Selves.SpendLess*`, `group.com.spendless.data`, `monthly_699_4daytrial`, `monthly_1999_4daytrial`.

## Build Commands

This is an Xcode project (no workspace, no CocoaPods). Shared scheme: `SpendLess` (also one scheme per extension).
```bash
# List simulators/schemes first; "iPhone 15" may not exist on this machine
xcodebuild -list -project SpendLess.xcodeproj
xcodebuild -project SpendLess.xcodeproj -scheme SpendLess -destination 'generic/platform=iOS Simulator' build
```
There are no unit or UI test targets.

**Important:** Must test on a physical device for Screen Time/Family Controls features. Simulator cannot test shield functionality.

## Architecture

### App Structure

```
SpendLess/
├── App/              # Entry point (SpendLessApp.swift: ModelContainer, deep links, RootView), Constants.swift
├── Models/           # SwiftData @Model classes + plain structs/enums
├── Services/         # Singletons managing app functionality
├── Views/            # SwiftUI views by feature: Onboarding, Dashboard, WaitingList, Graveyard,
│                     #   Intervention, NoBuy, LearningLibrary(+Tools), LeadMagnet, Settings (incl. PaywallView)
├── Components/       # Reusable UI components
├── Intents/          # App Intents + AppShortcutsProvider (Shortcuts automations trigger interventions)
├── Widgets/          # TemporaryAccessActivity.swift (Live Activity attributes + widget, compiled into the APP target)
├── Resources/        # Lottie JSON animations
├── Theme/            # Design system (Theme.swift)
├── Helpers/          # Currency, waiting-list, shield analytics, screenshot-mode data
├── Extensions/       # STALE template copies of the extensions — NOT the real extension code (see Gotchas)
└── *.md              # Planning docs (designdoc, implementationplan, LAUNCH_GUIDE, PRIVACY_POLICY, TERMS...) — mostly outdated
```

Main tabs (`MainTabView`): Home, Waiting, Learn, Settings.
Onboarding (`OnboardingCoordinatorView.OnboardingStep`): welcome → aboutYou → theCost → psychology → futureYou → yourGoal → howItWorks → firstResist → stayCommitted → screenTimeAccess → blockApps → ready → paywall.

The Xcode project uses **file-system synchronized groups**: every file dropped into `SpendLess/` is automatically part of the main app target (no pbxproj edit needed, but also no way to "forget" to add one).

### Screen Time Extensions (Separate Targets, top-level folders)

- **DeviceActivityMonitorExtension/** - Monitors device activity schedules (temporary-access expiry re-shields apps)
- **ShieldActionExtension/** - Handles user taps on shield overlay
- **ShieldConfigurationExtension/** - Customizes shield appearance
- **PanicButtonWidget/** - Home screen widget (`PanicButtonWidget`) and Control Center toggle (`PanicButtonWidgetControl`). `PanicButtonWidgetLiveActivity.swift` is the unused Xcode template (not in the bundle).

All extensions share data via App Groups (`group.Future-Selves.Unshop`). Extensions hardcode this string; the main app uses `AppConstants.appGroupID`.

### Key Services (Singletons)

| Service | Purpose |
|---------|---------|
| `AppState` | Global observable state, onboarding data, deep linking |
| `ScreenTimeManager` | Family Controls authorization, app selection, shield management |
| `InterventionManager` | Intervention flow state machine (breathing → HALT → reflection → celebration) |
| `ShieldSessionManager` / `ActivityManager` | Temporary access sessions with Live Activities |
| `SubscriptionService` | StoreKit 2 subscription management |
| `NotificationManager` | Local notifications (shield restore, waiting list check-ins, NoBuy daily check-in) |
| `WidgetDataService` | Writes widget data to App Group defaults |
| `MailerLiteService` | Optional email capture via Cloudflare Worker (queues offline submissions) |
| `LearningCardService`, `ToolCalculationService`, `AnalyticsManager` | Learning cards, calculator math, on-device shield analytics (no third-party analytics SDK) |

### Data Flow

1. **Main App ↔ Extensions:** Data shared via `UserDefaults(suiteName: AppConstants.appGroupID)`
2. **Shield triggers intervention:** Extension sets `interventionTriggered` flag, main app checks on `scenePhase` active
3. **Deep links:** `unshop://` hosts `addToWaitingList`, `breathingExercise`, `panic`/`panicButton`, `intervention?type=&app=`, `dashboard`, `waitinglist/{id}` (handled in `SpendLessApp.handleDeepLink`). No `CFBundleURLTypes` is declared in build settings — unverified whether external `unshop://` links work.

### Intervention Flow

The intervention system is a state machine in `InterventionManager`:
```
breathing → reflection → (logItem OR dopamineMenu) → celebration
                    ↓
              haltCheck → haltRedirect → celebration
```

Types: `.breathing`, `.haltCheck`, `.goalReminder`, `.quickPause`, `.fullFlow`

## Design System

All UI uses the design system in `Theme.swift`:

- **Colors:** `Color.spendLessPrimary` (terracotta), `.spendLessSecondary` (sage), `.spendLessGold` (celebrations)
- **Typography:** `SpendLessFont.title`, `.body`, `.caption` (SF Pro Rounded)
- **Spacing:** `SpendLessSpacing.xs` through `.xxxl`
- **Radius:** `SpendLessRadius.sm` through `.full`

## API Keys Configuration

The only external service is a Cloudflare Worker that proxies MailerLite email signups (no API key ships in the app).
`Config/Template.xcconfig` + `Config/README.md` describe an xcconfig setup, **but it is not wired up**: no target has a `baseConfigurationReference` and there is no `MAILERLITE_WORKER_URL` Info.plist key, so `AppConstants.mailerLiteWorkerURL` always uses its hardcoded fallback (`https://mailerlitetoken.rawlingreed.workers.dev`). `*.xcconfig` (except the template) and `Package.resolved` are gitignored (Package.resolved is nevertheless tracked).

Subscription product IDs are in `AppConstants.ProductIdentifiers`. There is no `.storekit` configuration file — sandbox/TestFlight testing only.

`AppConstants.isScreenshotMode` must stay `false` in shipped builds (it swaps in demo copy/data).

## Screen Time / Family Controls

**Critical:** Requires the Family Controls (Distribution) entitlement from Apple for App Store distribution. It was granted for the SpendLess bundle IDs; the owner must request it again for the four Unshop bundle IDs that use Screen Time. Development entitlement works for personal testing.

- Authorization: `AuthorizationCenter.shared.requestAuthorization(for: .individual)`
- App selection: `FamilyActivitySelection` stored in App Groups
- Shields: Applied via `ManagedSettingsStore`
- Temporary access: 10-minute sessions (`AppConstants.temporaryAccessDurationMinutes`) managed by `ShieldSessionManager`

## SwiftData Models

Models use `@Model` macro. The container schema (`SpendLessApp.sharedModelContainer`) includes:
- `UserGoal` - Savings goal with target amount and progress
- `WaitingListItem` - 7-day waiting period items
- `GraveyardItem` - Items user resisted buying (celebration/analytics)
- `Streak` - Current days streak
- `UserProfile` - Triggers, timings, commitment letter
- `NoBuyChallenge` - NoBuy challenge tracking with rules and stats (added 2026-01-01)
- `NoBuyDayEntry` - Daily check-in entries for NoBuy challenges (added 2026-01-01)
- `SpendingAudit`, `AuditItem` - Spending Audit tool (registered in the schema in 1.1; before that they were `@Model` but missing from the container)

Non-SwiftData persistence: App Group `UserDefaults` (widget data, sessions, selection, shield analytics), `UserDefaults.standard` (onboarding flag, learned cards, `PurchasedItemsStore`). No CloudKit/iCloud sync.

Enums are stored as raw `String` fields with computed accessors (e.g. `sourceRaw`) — never change an existing enum `rawValue`. `#Predicate` must use the literal string (e.g. `"waitingList"`).

### SwiftData Migration Rules (CRITICAL)

**When adding new properties to existing @Model classes, you MUST follow these rules to avoid data loss:**

```swift
// ✅ SAFE - Always provide default values
var newProperty: Bool = false
var newCount: Int = 0
var newName: String = ""
var newDate: Date = Date()

// ✅ SAFE - Or make properties optional
var newProperty: Bool?
var newDate: Date?

// ❌ UNSAFE - Will crash if existing data exists
var newProperty: Bool
var newCount: Int
```

**Why:** SwiftData performs lightweight migrations automatically, but it cannot infer values for new non-optional properties without defaults. If existing records exist, the app will crash with `SwiftDataError.loadIssueModelContainer`.

**Checklist before adding model properties:**
1. Does it have a default value? → Safe
2. Is it optional (`Type?`)? → Safe
3. Neither? → **Will crash and cause data loss**

For complex migrations (renaming, transforming data), use `VersionedSchema` and `SchemaMigrationPlan`. There is no `VersionedSchema` yet, and a failed container load calls `fatalError` (crash on launch for every user) — so test upgrades by installing the App Store build, adding data, then installing the new build over it.

## Conventions

- SwiftUI + `@Observable` singletons injected via `.environment(...)`; SwiftData via `@Query`/`modelContext`.
- Prefer cancellable `Task { try await Task.sleep(for:) }` over `DispatchQueue.main.asyncAfter` (see `criticalissues.md`).
- Use `formatCurrency(_:)` from `Helpers/CurrencyHelpers.swift`; keep money as `Decimal`.
- `@Query` with predicates instead of loading all rows and filtering.
- No `print` in shipping code (removed in the release-prep commit).
- History shows feature work on `claude/*` branches merged by PR into `main`; ask the owner before committing (studio rule).

## Gotchas

- **Once Unshop is live:** never rename models/properties/enum raw values, the App Group ID, or product IDs without a migration plan. `ModelConfiguration(groupContainer: .automatic)` puts the store in the App Group container — changing entitlements can "lose" user data.
- **Keep every target's version, build and min iOS identical.** Bump all 5 targets together (fixed 2026-11-26; previously extensions were 1.0/1 at iOS 26.1).
- **Every target needs the `group.Future-Selves.Unshop` App Group entitlement.** Shield and DeviceActivity extensions were missing it until 2026-11-26. The App Group must also be enabled on those extension App IDs in the developer portal (Xcode automatic signing does this). Verify on device that shield → app handoff and session expiry work.
- **Privacy manifests:** each target has its own `PrivacyInfo.xcprivacy` (added 2026-11-26). Update the app's manifest and the App Store privacy label together if data collection changes.
- **Live Activity likely never shows:** `TemporaryAccessActivityWidget` lives in the app target (not in `PanicButtonWidgetBundle`), and there is no `NSSupportsLiveActivities` key.
- **`SpendLess/Extensions/` is dead template code compiled into the main app** (synchronized group). Edit the top-level extension folders instead.
- **`.md` docs inside `SpendLess/`** are in a synchronized group, so they are likely copied into the app bundle.
- **Paywall text comes from StoreKit:** trial length (`introductoryOffer` + `isEligibleForIntroOffer`), prices and the "Save X%" badge are computed from real products. Never hardcode prices or trial lengths. The 3.1.2 disclosure and Terms/Privacy links (`AppConstants.LegalURLs`) must stay on the paywall.
- **Hard paywall after onboarding:** `RootView.isLockedOut` covers the app with `SpendLessPaywallView(isLapsed: true)` when `subscriptionStatus == .notSubscribed` (never while `.unknown`). Status is re-checked on every foreground. Entitlement = present in `Transaction.currentEntitlements` and not revoked; don't compare `expirationDate` to now (breaks Billing Grace Period).
- **Live Activity:** UI is in `PanicButtonWidget/TemporaryAccessLiveActivity.swift`, attributes are duplicated in `SpendLess/Widgets/TemporaryAccessActivity.swift`. Keep both copies identical.
- Many planning docs (LAUNCH_GUIDE, REMAINING_TASKS_PRIORITY, PAYWALL_USAGE) still mention RevenueCat/Superwall and unchecked launch tasks — treat as historical. `criticalissues.md` (root) is the most accurate list of known code issues.
- Simulator can't exercise Screen Time; don't claim shield fixes work without a device test.
- **Small screens:** onboarding screens with a lot of content use `OnboardingScrollableLayout` (in `OnboardingCoordinatorView.swift`): content scrolls, main button pinned. Check new or changed onboarding screens on an iPhone SE simulator; the "UI is terrible" review came from the first question screen overflowing there.

## Dependencies

- **Lottie** 4.5.2 (SPM, airbnb/lottie-ios) - Celebration animations
- Native frameworks: FamilyControls, ManagedSettings, ManagedSettingsUI, DeviceActivity, StoreKit 2, SwiftData, WidgetKit, ActivityKit, AppIntents, UserNotifications
