[![CI](https://github.com/lolay/investigo-swift/workflows/CI/badge.svg)](https://github.com/lolay/investigo-swift/actions)<br/>
A tracking wrapper to assist with having different trackers per locale, logging to
multiple trackign libraries and even logging to just OSLog.

The following libraries can be added:
* Firebase Analytics
* Firebase Crashlytics
* Telemetry Deck

## Telemetry Deck test mode

By default TelemetryDeck marks signals as test traffic in Debug builds and live traffic
in Release builds. A Release build that isn't production (TestFlight, ad hoc, internal QA)
would send live signals, so pass `isTestMode` to override. `nil` keeps the SDK default.

```swift
let isTestFlight = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"

let tracker = LolayTelemetryDeckTracker(
    appID: "YOUR-APP-ID",
    globalScope: "App",
    isTestMode: isTestFlight ? true : nil
)
```

The package doesn't detect the build type; that stays with the app. `tracker.isTestMode`
reports the resolved value.
