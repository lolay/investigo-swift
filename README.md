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

## Migrating from 6.x

7.0.0 moved the vendor trackers out of `LolayInvestigo` into their own products. The
tracker APIs are unchanged.

1. Depend on `LolayInvestigoFirebase` and/or `LolayInvestigoTelemetryDeck` alongside,
   or instead of, `LolayInvestigo`.
2. Add `import LolayInvestigoFirebase` or `import LolayInvestigoTelemetryDeck` next to
   the existing `import LolayInvestigo` in the files that create those trackers.

An app that used only `LolayOSLogTracker` changes nothing and stops linking Firebase and
TelemetryDeck.
