# Unshop Roadmap

_Last reviewed 2026-11-27. App Store Connect, sales and reviews data were not checked._

## Status

**Unshop is a new App Store app** (name "Unshop: No Buy Blocker"), not a rename of the live SpendLess app. IDs confirmed by the owner 2026-11-27 (see `CLAUDE.md` Store facts): bundle ID `Future-Selves.Unshop`, App Group `group.Future-Selves.Unshop`, products `unshop_pro_monthly` ($2.99) and `unshop_pro_annual` ($19.99), each with a 3-day free trial set up as the App Store introductory offer (owner decision 2026-11-28; was 7 days). Subscription-only with the hard paywall. Listing draft: `../../marketing/brand/unshop-listing-draft-2026-11-27.md`; every feature it names must be in the shipping build.

**Version: 1.0 (1)** on every target (a new app record starts its own numbering).

**Owner decisions 2026-11-28:**
- App Store category: Lifestyle (primary).
- Free vs Pro: same as SpendLess today. Everything is behind the subscription: onboarding ends on a paywall with no skip, and after onboarding anyone without an active subscription (trial and grace period count as active) gets a full-screen paywall over the whole app. A lapsed user keeps their data on the device, can restore or resubscribe, and can turn off app blocking; nothing else is usable until they resubscribe.
- Support address: `support@yourfutureself.is`.
- SpendLess (the old app) stays up with its subscriptions taken off sale, and is removed after the last subscription expires.

**Git:** Unshop work lives on the `unshop` branch. `main` still holds the live SpendLess app; the live commit is tagged `spendless-1.1` (`38467ef`) so a SpendLess hotfix stays possible. The owner decides when `unshop` replaces `main`.

## Unshop release (2026-11-27, branch `unshop`; builds for the simulator)

Done in code:
- Renamed to Unshop: display name, bundle IDs, App Group, product IDs, user-facing strings, Shortcuts/Settings text, Control Center control kind, `unshop://` deep links.
- First-prompt layout bug fixed ("UI is terrible" review): on an iPhone SE the first question screen overflowed, hiding the back button and Continue. It now scrolls with Continue pinned. The welcome, psychology, future-you, how-it-works and Screen Time permission screens were fixed for small screens too. Checked on iPhone SE and iPhone 17 simulators.
- Paywall: trial text comes only from the StoreKit intro offer; 3.1.2 disclosure and Terms/Privacy links present. If products fail to load it shows a "Try Again" card (Restore Purchases and the legal links stay available) instead of a dead end.
- Lapsed subscribers who turn blocking off: the choice is saved, and blocking comes back whenever the subscription becomes active again (paywall, restore, or a renewal made outside the app).
- Screen Time permission screen no longer says "100% private"; it now says the only thing collected is an optional email address, matching the privacy manifest.
- Learning-library cards: unsourced statistics removed; cards that name a real study show a "Source:" line.
- Internal `.md` docs under `SpendLess/` no longer ship in the app bundle.
- `unshop://` is not registered as a URL scheme, and doesn't need to be: widget taps use `widgetURL` (delivered to the containing app), the Control Center button uses an `openAppWhenRun` intent, and notifications pass links through the App Group. The device test should still confirm the widget tap.

Needed from the owner before submission:
1. IDs confirmed 2026-11-27 (see `CLAUDE.md` Store facts). Create the App Store Connect record, both products with the 3-day free-trial intro offer, and the App Group.
2. Request Family Controls (Distribution) for `Future-Selves.Unshop` and its three Screen Time extensions.
3. Create the `support@yourfutureself.is` mailbox. Decided 2026-11-28; Settings and the bundled terms/privacy docs already use it.
4. New app icon. The current one is the SpendLess wallet-and-leaf (an AI-generated PNG with a darker patch in the bottom-right corner). No other image assets carry SpendLess branding.
5. Publish the terms and privacy pages; make sure the privacy policy names Unshop, MailerLite and Screen Time.
6. Listing fix: "stays on your iPhone… no tracking" is not fully true while the optional email signup sends the address to MailerLite. Reword, or remove the email signup.
7. Device test on a real iPhone: shield shows, tapping it leads to the intervention, temporary access re-shields on expiry, widget and Control Center button open the app.
8. ~~Onboarding dopamine line~~ Decided 2026-11-28: "Shopping addiction is a dopamine problem… dopamine systems heal" stays exactly as it is in Unshop (it passed review before).

## Blockers to next App Store release (SpendLess, 2026-11-26; superseded by the Unshop section above)

**Progress 2026-11-26 (uncommitted on `main`; builds for simulator and device):**
- ✅ #2 Extensions lowered to iOS 18.6.
- ✅ #3 All targets set to the same version (now 1.0 (1) for Unshop, a new app record).
- ✅ #4 App Group added to the Shield and DeviceActivity extension entitlements. Needs a device test.
- ✅ #5 Privacy manifests added to the app and all 4 extensions (UserDefaults CA92.1/1C8F.1; email address collected for app functionality and marketing). The App Store privacy label must match.
- ✅ #6 Paywall: trial length, prices and "Save X%" now come from StoreKit; auto-renew disclosure and Terms/Privacy links added; "$34.99"/"$6.99" fallbacks removed.
- ✅ #8 `SpendingAudit` and `AuditItem` registered in the schema.
- ⏳ #1 Confirm what's live (owner) and #7 upgrade-install test on a real device: still to do.
- ✅ Hard paywall (owner decision): after onboarding, people with no active subscription get a full-screen paywall with no close button. It offers "Turn off app blocking" so nobody is stuck with shielded apps. Grace-period subscribers are no longer treated as expired.
- ✅ Live Activity: UI moved into the widget extension, `NSSupportsLiveActivities` enabled, countdown ticks by itself, stale state after it ends. Template Live Activity deleted. Needs a device test.
- Owner decision: the dopamine/ADHD wording stays (research-backed, already approved).

1. **Confirm what's live.** Find out the live version and build number, the real product prices and trial lengths in App Store Connect, and whether the live build included the NoBuy models. Tag the release commit afterwards; no git tags exist today.
2. **Extension deployment target.** The four extensions are set to iOS 26.1 and the app to 18.6. Lower the extensions to 18.6, or raise the app's minimum on purpose. Otherwise shields, the monitor and the widget probably fail on iOS 18.6–26.0.
3. **Version alignment.** The extensions are at 1.0 (1) and the app at 1.1 (2). Set every target to the same `MARKETING_VERSION`, and raise `CURRENT_PROJECT_VERSION` above the live build.
4. **App Group entitlement on extensions.** `ShieldActionExtension` and `ShieldConfigurationExtension` read and write `group.com.spendless.data` without the entitlement, and so does `DeviceActivityMonitorExtension`. Add the group to each one, then test on a device that tapping a shield opens the intervention and that apps are re-shielded when temporary access expires.
5. **Add `PrivacyInfo.xcprivacy`.** The app uses UserDefaults, so it needs the required-reason entry CA92.1. Declare an email address (optional, MailerLite) as collected data, matching the App Store privacy label. Apple requires a privacy manifest for submissions.
6. **Paywall compliance (guideline 3.1.2).**
   - Add text saying the subscription auto-renews and how to cancel.
   - Add tappable links to the Terms of Use (EULA) and the Privacy Policy.
   - Take the trial length from `product.subscription?.introductoryOffer` instead of the hardcoded "7-day free trial". The product IDs say 4 days.
   - Calculate the "Save X%" badge from real prices instead of hardcoding "Save 50%".
   - Remove the "$34.99" fallback price.
7. **Device regression pass on an upgrade install.** Install the App Store build, create goals, waiting-list items and graveyard entries, then install the new build over it. Check that the data survives: a failed container load is a `fatalError`, which would crash the app at launch for every user.
8. **SpendingAudit models.** `SpendingAudit` and `AuditItem` are missing from the `ModelContainer` schema, but the Dashboard queries them and the Spending Audit tool inserts them. Either add them to the schema (adding new entities is a safe migration) or confirm on a device that this doesn't crash.

## Next version (after Unshop 1.0)

In priority order:
1. **Learning-card progress is lost on relaunch.** `DarkPatternCard` gets a new random `UUID()` every launch, and `LearningCardService` saves learned dates by that ID, so "learned" cards probably reset each launch. Give each card a fixed ID.
2. **Clean up dead code.** Delete `SpendLess/Extensions/` (stale template copies compiled into the app) and move the `.md` docs out of `SpendLess/` (they're already excluded from the bundle).
3. **Health-claim copy pass** (studio rules). Review the "ADHD Specific" lessons for anything that sounds like treatment.
4. **Error handling on `modelContext.save()`.** The `try?` calls fail silently (see `criticalissues.md`).

## Backlog

- `VersionedSchema` / `SchemaMigrationPlan` before any non-additive model change.
- Singleton enforcement for `UserProfile` and `Streak`, so duplicate rows can't appear.
- Keep money values as `Decimal` from start to finish; the widget and InterventionManager still convert to Double.
- Enum-based sheet state in `WaitingListView`.
- No-goal mode ("cash pile" dashboard) and the remaining notification types: streak milestones, weekly summary, re-engagement.
- Sharing from `CommitmentAnniversaryView` (TODO), custom category in the Spending Audit (TODO), cost-per-use in the waiting list (TODO).
- Accessibility labels for emoji, and layouts that don't hardcode `UIScreen.main.bounds` sizes.
- Wire up the xcconfig for `MAILERLITE_WORKER_URL`, or delete `Config/`. Today the code always uses its hardcoded fallback.
- Unit tests for the calculators and NoBuy streak math. There are no test targets.
- A `.storekit` config file for local paywall testing.
- Apple Intelligence ideas (`SpendLess/AppleIntelligenceFeatures.md`).
- Delete the about 20 merged `claude/*` and `cursor/*` remote branches (owner approval needed).

## Store listing / ASO notes

The live listing wasn't checked; confirm the current title, subtitle and keywords with the owner. From the code:
- Positioning: "stop impulse buying" through a pause before purchase, not budgeting or expense tracking. It's warm and celebrates progress rather than shaming, and it's aimed at women aged 22–45.
- Phrases used in screenshot mode (`ScreenshotDataHelper`): "Learn to Stop Impulse Spending", "Impulse-Free Streak", "saved from impulse buys", "Urge to shop?".
- Likely keywords: impulse buying, stop shopping, shopping blocker, no buy challenge, spending tracker, save money, mindful spending, shopping addiction (use "habit" wording in the copy), app blocker, screen time.
- Differentiators: real app blocking through Screen Time; the 7-day waiting list; the "graveyard" of purchases you skipped; NoBuy challenges with a calendar; a Control Center panic button and widget; Shortcuts automations.
- The NoBuy challenge feature (if it isn't in the live build) suits a "What's New" note and January "no-buy" seasonal promotional text.
- Category: Lifestyle (primary, owner decision 2026-11-28). A secondary category is still open.
- The privacy policy and terms are at yourfutureself.is. Check that both pages are live, and that the privacy policy names MailerLite and the Screen Time usage.

## Risks

- **Health and medical claims (guideline 1.4.1 and studio rules).** In-app copy calls shopping an "addiction" and says "dopamine systems heal", and the lessons include an ADHD section. Keep the wording to habits and support, never treatment.
- **Subscription disclosure (3.1.2).** Fixed in code; App Review will still check that the intro offer in App Store Connect matches what the paywall shows. A hard paywall with no way to dismiss it is allowed, but reviewers look hard at trial copy and at products that fail to load.
- **Privacy wording.** Every privacy claim (in-app, listing, privacy policy, App Store label) must match `PrivacyInfo.xcprivacy`: the only data collected is an optional email address sent to MailerLite.
- **Family Controls.** The app depends on the distribution entitlement. Changes to how shields work, such as making blocking easy to bypass, or extension crashes, will show up in reviews quickly.
- **Data loss on update.** There is no versioned schema, a failed migration calls `fatalError`, and the store lives in the App Group container. A careless model change crashes the app at launch for every user.
