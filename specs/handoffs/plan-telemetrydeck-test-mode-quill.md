# Plan: TelemetryDeck test mode in LolayTelemetryDeckTracker

Status: planned, not started. Branch `claude/fervent-cannon-lxy82x`.

## What's true today

`LolayTelemetryDeckTracker.init(appID:naming:globalScope:)` builds a
`TelemetryDeck.Config(appID:)` and calls `TelemetryDeck.initialize(config:)`.
It never touches `testMode`, so every signal gets the SDK default.

In TelemetryDeck SwiftSDK 2.14.2 (the resolved version),
`TelemetryManagerConfiguration.testMode` is a settable `Bool` backed by an
optional. Unset, it returns `true` under `#if DEBUG` and `false` otherwise,
evaluated in the SDK's own build (Xcode and SwiftPM both define `DEBUG` for
package targets in a Debug build). Each signal carries
`isTestMode: configuration.testMode`, read at send time.

The gap: a Release build that isn't production (TestFlight, ad hoc, an internal
QA build) sends live signals, and a consumer of this package has no way to say
otherwise without dropping to the SDK.

## What changes

```swift
// before
public init(appID: String,
            naming: LolayTrackerNamingStrategy = LolayDotNotationNaming(),
            globalScope: LolayTrackerScope? = nil)

// after
public init(appID: String,
            naming: LolayTrackerNamingStrategy = LolayDotNotationNaming(),
            globalScope: LolayTrackerScope? = nil,
            isTestMode: Bool? = nil)

public let isTestMode: Bool   // the value TelemetryDeck will stamp on signals
```

`nil` leaves the SDK default alone (DEBUG-driven), so existing callers see no
change. `true` or `false` overrides it. `isTestMode` exposes the resolved value
(read back from the config after the override), so an app can log or display
it and tests can assert on it.

Decisions:

- **Init parameter, not a mutable property.** Immutable by default. The config
  is a reference type and the SDK reads it per signal, so a runtime setter would
  work, but it leans on that SDK internal and nobody needs to toggle mid-session
  yet. Trigger to add one: a consumer wants an in-app QA switch.
- **`Bool?` with `nil` meaning "SDK default"**, not `Bool = false`. A non-optional
  default would silently flip Debug builds to live mode.
- **Named `isTestMode`**, per the boolean-prefix rule, though the SDK calls it
  `testMode`. A doc comment names the SDK property it maps to.
- Last parameter, defaulted, so the change is source compatible: minor bump at
  the next release.

## m1 - Expose test mode

#### s1 - Add the parameter and property [exec]

`Sources/LolayInvestigo/LolayTelemetryDeckTracker.swift`:

- Add `isTestMode: Bool? = nil` as the last init parameter.
- After building `config`, `if let isTestMode { config.testMode = isTestMode }`,
  then assign `self.isTestMode = config.testMode` before `super.init` (stored
  `let` must be set first), then `TelemetryDeck.initialize(config:)`.
- Doc comment on both: `nil` keeps TelemetryDeck's default (test mode in Debug,
  live in Release); set it to mark TestFlight or internal builds as test traffic.

#### s2 - Tests [exec]

`Tests/LolayInvestigoTests/LolayTelemetryDeckTrackerTests.swift`, Swift Testing:

- `testModeDefaultsToSDKBehavior`: no argument; expect `isTestMode == true`
  (the test target builds Debug). Comment that this asserts the SDK's DEBUG
  default and would flip in a Release test run.
- `testModeOverrideTrue` / `testModeOverrideFalse`: `#expect` the passed value
  comes back.

These assert the wrapper's contract, not the wire payload: the SDK exposes no
public read of the active configuration, and faking `TelemetryDeck` (a static
enum) would mean an injection seam this one flag doesn't justify.

#### s3 - Docs [fast]

`README.md`: one short TelemetryDeck section with the init call showing
`isTestMode`, e.g. driven by a build setting or `Bundle.main.appStoreReceiptURL`
check for TestFlight. Leave the detection to the app; the package doesn't guess.

## Verification

Can't build on this runner (Linux; Firebase and TelemetryDeck need Apple SDKs).
CI on the PR (`xcodebuild ... test` on Xcode 27, iOS 27 simulator) is the gate.

## Execution

One PR, one session. Highest tier `[exec]`: Sonnet, medium effort, or this
session. Review tier `[check]`: public API addition, no risk tags.
