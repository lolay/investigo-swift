Today trackers aren't `Sendable` and don't synchronize their state; #9 documented that as a single-thread contract. A Swift 6 app can't hand a tracker to a background task without a `nonisolated(unsafe)` or `@unchecked Sendable` workaround, and once it does, setting a global parameter while another task logs an event is a data race on a `Dictionary`, which can crash.

This makes `LolayTracker` `Sendable` and puts each tracker's mutable state behind a `Mutex`, so trackers can be called from any thread, task or actor. It ships in 7.0.0 alongside the product split (not yet tagged), so consumers take both changes in one upgrade. Fixes #8.

## Before and after

| Consumer code | Before | After |
| --- | --- | --- |
| `Task.detached { tracker.logEvent(…) }` | compile error: not `Sendable` | compiles |
| `setGlobalParameter` while another task logs | data race, can crash | locked; the event carries the old or new value |
| Global `let tracker` | needs `nonisolated(unsafe)` | plain `let` |
| Own type conforming to `LolayTracker` | any class | must be `Sendable` (error in Swift 6 mode) |
| Subclass of `LolayBaseTracker` | anything | warning until it restates `@unchecked Sendable` |
| Concrete trackers | `public class` | `public final class` (no external effect) |

## Review guide

Review tier: [study] [concurrency], because the public `LolayTracker` protocol gains `Sendable` and every tracker gains a lock.
Blast radius: any 7.0 consumer with its own `LolayTracker` conformer or `LolayBaseTracker` subclass; nothing is tagged yet, so a revert is safe.
Review time: ~15 min
Docs: no docs map; README gains "Thread safety" and migration steps 3 to 5 (item 7)

1. [study] [concurrency] [`LolayTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-e308531a65661751de96375e974678039be97b7878bb2a94eb2b9e6624094908): the doc comment states the contract the locks below deliver
2. [study] [concurrency] [`LolayBaseTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-cab24bfb6e5de515f67d9c6421635b1cb12688c44f2d48cb46702cab772f0146): `resolveEventName` reads `globalScope` once, so one name never mixes two scopes
3. [study] [concurrency] [`LolayMultipleTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-08467ed544c9adacc15d3d80f83f12853b999a944baea19207f8142e4d8eed6b): each forward iterates a snapshot; no lock is held while a child runs
4. [study] [concurrency] [`LolayTelemetryDeckTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-e8e4c5c1ede27c442877383667053a68c273b875f65540a0e8cbbd20b3861807): `TelemetryDeck.signal` is never called with the lock held
5. [check] [`LolayConcurrencyTests.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-7fb2dfc50a67d8446a8d2ddeb9569f16b22595c1ff14b2065892cb457d91dce5), [`LolayTelemetryDeckTrackerTests.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-0d0988e865265ad617b80d025d171d56a7d5b76853293d4fea393f6e340629eb): the hammer tests assert counts and values, not just "didn't crash"
6. [check] [`RecordingTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-de5a96bbe7d6b792a72ff79c1a22a6ff28fc3d45c0722c7a9ee5ea2c0096f884), [`main.yml`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-7829468e86c1cc5d5133195b5cb48e1ff6c75e3e9203777f6b2e379d9e4882b3): the recorder keeps its read API; CI now runs under Thread Sanitizer
7. [skim] [`README.md`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-b335630551682c19a781afebcf4d07bf978fb1f8ac04c6bf87428ed5106870f5), [`LolayOSLogTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-49dbe7d8a113a67c676dae4308eb79918a7cc22f41a8c68a486b3e134975d031), [`LolayNoTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-93d9449fe043c3ae1ca97ac2a2b2f61caed5add276104bb9e7becf55473f128c), [`LolayFirebaseTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-22cca044e4d55401fb04b09d3ca07d42ba79bff1c824902cee10bb4d47d06c43), [`LolayCrashlyticsTracker.swift`](https://github.com/lolay/investigo-swift/compare/main...claude/kind-thompson-jpiig4#diff-bd40c498d69802c9d005a0abdc07a639cc60a3a21c3a9e495fcf8259971d87e4)

## Validation

- `swift test --sanitize=thread` (macOS 27.2): pass, 88 tests, no TSan reports
- `xcodebuild … -enableThreadSanitizer YES test` (iOS 27.2 simulator, the CI command): pass, 88 tests
- Lock removed from the TelemetryDeck tracker: `globalParameterWritesRaceWithEvents` gets TSan data-race reports and a SEGV, so the test fails if the fix is reverted
- A subclass that doesn't restate `@unchecked Sendable`: compiler warns "must restate inherited '@unchecked Sendable' conformance"
- CI on the `xcode-27` runner: pending on this PR
- Deskhound against this branch: not run; it's on 6.1.0 and needs the 7.0 product migration first. Its two test fakes are already `@unchecked Sendable`, so the `Sendable` change needs nothing from it.

## Rollback

Revert the squash commit. 7.0.0 isn't tagged, so no consumer has resolved this.

<details open>
<summary>[study] Concurrency</summary>

| State | Guard | Read path |
| --- | --- | --- |
| `globalScope` (base) | `Mutex` | copied out once per event name |
| `trackers` (multiple) | `Mutex` | snapshot, then forward with no lock held |
| `log` (OSLog) | `Mutex` | copied out per call |
| Global parameters (TelemetryDeck) | `Mutex` | snapshot, merge and signal outside the lock |

Each call is atomic; there's no ordering across threads. A `LolayMultipleTracker` fan-out isn't atomic across children: an event logged mid-`setGlobalParameters` can reach one child before the update and another after. Firebase and Crashlytics keep no state of their own, and their SDKs are thread-safe.

</details>

<details>
<summary>Decisions</summary>

- `Sendable` over `@MainActor`: pinning a logger to the main actor makes every background log hop, and sync nonisolated code can't call it.
- `Mutex` over `OSAllocatedUnfairLock`: the standard library's lock, within the v26 platform floors.
- Kept the `LolayBaseTracker` class hierarchy. Checked `Sendable` would need `final` classes with no superclass, which breaks every subclass; `@unchecked` plus the compiler's restate warning covers it.
- `trackers` and `log` stay settable, behind the lock, rather than becoming `let`, to avoid a further break.
- In 7.0.0 rather than a later 8.0.0: 7.0.0 isn't tagged, so one upgrade carries both breaks.

</details>
