//
//  Copyright © 2020, 2023, 2026 Lolay, Inc.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import Foundation

/// A destination for analytics events, errors and identity.
///
/// Trackers are `Sendable`: call them from any thread, task or actor. Every tracker in this
/// package guards its mutable state (global scope, global parameters, child trackers) with
/// a lock, so setting a global parameter while another thread logs an event is safe. A call
/// to a single tracker is atomic, but there is no ordering across threads: an event logged
/// while a parameter changes carries either the old value or the new one. A
/// `LolayMultipleTracker` fan-out isn't atomic across its children.
///
/// A conforming type must keep that promise. Hold mutable state behind a lock such as
/// `Mutex`, and don't call out to other trackers or SDKs while holding that lock. A lock
/// that only orders calls to a destination, and guards no state, can be held across them.
public protocol LolayTracker: Sendable {
    // MARK: - Identity & global parameters (existing)

    func setIdentifier(_ identifier: String)
    func setVersion(_ version: String)
    func setEmail(_ email: String)
    func setName(_ name: String)
    /// Replaces every global parameter. Global parameters go on every event, page and error
    /// a tracker sends, in whatever form its destination can filter on; an event's own
    /// parameter wins over a global one with the same key.
    func setGlobalParameters(_ globalParameters: [String: String])
    /// Adds or replaces one global parameter.
    func setGlobalParameter(_ value: String, forKey key: String)
    /// Removes one global parameter.
    func removeGlobalParameterForKey(_ key: String)

    // MARK: - Flat string event API (existing)

    func logEvent(_ name: String)
    func logEvent(_ name: String, withDictionary dictionary: [String: String])

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead and action of -page")
    func logPage(_ name: String)
    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead and action of -page")
    func logPage(_ name: String, withDictionary dictionary: [String: String])

    // MARK: - Error logging (existing)

    func logError(_ error: Error)
    func logError(_ error: NSError)
    func logException(_ exception: NSException)

    // MARK: - Global scope (new in v6)

    var globalScope: LolayTrackerScope? { get set }

    // MARK: - Structured scope + action API (new in v6)

    func logEvent(scope: LolayTrackerScope, action: String)
    func logEvent(scope: LolayTrackerScope, action: String,
                  parameters: [String: String])
    func logEvent(scope: LolayTrackerScope, action: String,
                  parameters: [String: String], numericValue: Double?)
}
