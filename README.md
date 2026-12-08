[![CI](https://github.com/lolay/investigo-swift/workflows/CI/badge.svg)](https://github.com/lolay/investigo-swift/actions)<br/>
A tracking wrapper to assist with having different trackers per locale, logging to
multiple trackign libraries and even logging to just OSLog.

## Products

The package ships one product per vendor, so an app links only the SDKs it uses.

| Product | Trackers | Brings in |
|---|---|---|
| `LolayInvestigo` | `LolayOSLogTracker`, `LolayMultipleTracker`, `LolayNoTracker`, `LolayBaseTracker` | nothing |
| `LolayInvestigoFirebase` | `LolayFirebaseTracker`, `LolayCrashlyticsTracker` | Firebase Analytics, Firebase Crashlytics |
| `LolayInvestigoTelemetryDeck` | `LolayTelemetryDeckTracker` | TelemetryDeck |

The vendor products include the core, so depending on `LolayInvestigoTelemetryDeck` alone
is enough. Import both modules where you use a vendor tracker (`import LolayInvestigo` and
`import LolayInvestigoTelemetryDeck`): the shared tracker API is declared in the core, and
projects with Swift's MemberImportVisibility feature on need that import to call it. SwiftPM
still downloads every vendor package when it resolves Investigo, but it only builds and
links the products a target depends on.

With XcodeGen, list the products each target needs:

```yaml
packages:
  LolayInvestigo:
    url: https://github.com/lolay/investigo-swift
    from: 7.0.0

targets:
  MyApp:
    dependencies:
      - package: LolayInvestigo
        product: LolayInvestigoTelemetryDeck
      - package: LolayInvestigo
        product: LolayInvestigoFirebase
```

With `Package.swift`:

```swift
.product(name: "LolayInvestigoTelemetryDeck", package: "investigo-swift"),
```

## Telemetry Deck test mode

By default TelemetryDeck marks signals as test traffic in Debug builds and live traffic
in Release builds. A Release build that isn't production (TestFlight, ad hoc, internal QA)
would send live signals, so pass `isTestMode` to override. `nil` keeps the SDK default.

```swift
import LolayInvestigo
import LolayInvestigoTelemetryDeck

let isTestFlight = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"

let tracker = LolayTelemetryDeckTracker(
    appID: "YOUR-APP-ID",
    globalScope: "App",
    isTestMode: isTestFlight ? true : nil
)
```

The package doesn't detect the build type; that stays with the app. `tracker.isTestMode`
reports the resolved value.

## Global parameters

Global parameters go on everything a tracker sends, so you can filter on them server side.
Set them once and every event, page and error carries them; an event's own parameter wins
over a global one with the same key. `setGlobalParameters` replaces the whole set.

```swift
tracker.setGlobalParameter("JR", forKey: "GARY")
```

| Tracker | Where `GARY=JR` goes |
| --- | --- |
| TelemetryDeck | A parameter on every signal |
| Firebase Analytics | A default event parameter, on every event (register it as an event-scoped custom dimension to filter in reports; it counts toward the event's 25 parameters) |
| Crashlytics | A custom key on every crash and non-fatal report |
| OSLog | In every log line |

They last for the process. Firebase keeps default event parameters across launches, so the
first `LolayFirebaseTracker` clears them. Firebase has one set per process: create one
`LolayFirebaseTracker`, after `FirebaseApp.configure()`.

Change global parameters from one place. Through a `LolayMultipleTracker`, two concurrent
changes can reach its children in different orders and leave them with different values.

## Thread safety

`LolayTracker` is `Sendable`. Call a tracker from any thread, task or actor, and keep it
in a plain `let` (a global, a static, or a `Sendable` type) without `nonisolated(unsafe)`.
Each tracker guards its own state, so setting a global parameter while another task logs
an event is safe. There's no ordering across threads: an event logged while a parameter
changes carries the old value or the new one. `LolayMultipleTracker` forwards to its
children one at a time, so a change it fans out can reach one child before another.

## Migrating from 6.x

7.0.0 moved the vendor trackers out of `LolayInvestigo` into their own products and made
trackers `Sendable`. The tracker methods are unchanged.

1. Depend on `LolayInvestigoFirebase` and/or `LolayInvestigoTelemetryDeck` alongside,
   or instead of, `LolayInvestigo`.
2. Add `import LolayInvestigoFirebase` or `import LolayInvestigoTelemetryDeck` next to
   the existing `import LolayInvestigo` in the files that create those trackers.
3. A type of your own that conforms to `LolayTracker` must now be `Sendable`. Keep its
   mutable state behind a lock such as `Mutex`, or mark a test double
   `@unchecked Sendable`.
4. A subclass of `LolayBaseTracker` must restate `@unchecked Sendable` (the compiler
   warns until it does) and guard any state it adds the same way.
5. Delete the `nonisolated(unsafe)` or `@unchecked Sendable` workarounds that existed
   only because trackers weren't `Sendable`.

Setting `globalScope` on a `LolayMultipleTracker` now sets it on each of its current
children. Before 7.0.0 it did nothing, and each child kept the scope it was created with.

Global parameters changed too (see [Global parameters](#global-parameters)):

- Firebase sends them as default event parameters, on every event, instead of user
  properties. Firebase keeps the old user properties at their last values, so users stay
  in audiences built on them: clear each one once with
  `Analytics.setUserProperty(nil, forName:)`.
- `setGlobalParameters` on Firebase and Crashlytics now replaces the whole set, removing
  keys it no longer has, as TelemetryDeck always did.
- OSLog lines include them; before, the OSLog tracker ignored them. Every line now writes
  `parameters=` with quoted keys and values (flat events used to write `dictionary=`), and
  leaves it out when there are none.
- `LolayBaseTracker` gains public `globalParameters`, `mergedParameters(_:)` and
  `exchangeGlobalParameters(_:)`. A subclass that declares a member with one of those names
  must rename it.

An app that used only `LolayOSLogTracker` and kept no tracker types of its own changes
nothing and stops linking Firebase and TelemetryDeck. The concrete trackers are now
`final`; they were never subclassable outside the package.
