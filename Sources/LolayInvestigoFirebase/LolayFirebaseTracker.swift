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

// FirebaseAnalytics ships only for iOS, macOS, Mac Catalyst and tvOS.
#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
import Foundation
import LolayInvestigo
import Synchronization

/// Sends events to Firebase Analytics.
///
/// Global parameters are Firebase default event parameters, which Firebase adds to every
/// event it logs, its automatic ones included, and which count toward each event's limit of
/// 25 parameters. To filter on one in Google Analytics reports, register it as an
/// event-scoped custom dimension.
///
/// Firebase keeps one set of defaults per process, so create one `LolayFirebaseTracker`,
/// after `FirebaseApp.configure()`; a second one would share and overwrite the first's.
public final class LolayFirebaseTracker: LolayBaseTracker, @unchecked Sendable {
    // Firebase keeps default event parameters across launches. Clearing them once per process
    // makes them last only as long as the process, like every other tracker's.
    private static let clearsPersistedDefaults: Void = Analytics.setDefaultEventParameters(nil)

    // Holds each global parameter change across both the stored copy and the SDK call, so
    // two concurrent changes reach Firebase in the order they were stored. It guards nothing
    // else, and Firebase never calls back into the tracker.
    private let destinationOrder = Mutex(())

    override public init(naming: LolayTrackerNamingStrategy = LolaySnakeCaseNaming(),
                         globalScope: LolayTrackerScope? = nil) {
        super.init(naming: naming, globalScope: globalScope)
        Self.clearsPersistedDefaults
    }

    // MARK: - Identity & global parameters

    override public func setIdentifier(_ identifier: String) {
        Analytics.setUserID(identifier)
    }

    override public func setGlobalParameters(_ globalParameters: [String: String]) {
        destinationOrder.withLock { _ in
            let previous = exchangeGlobalParameters(globalParameters)
            Analytics.setDefaultEventParameters(Self.defaultEventParameters(replacing: previous, with: globalParameters))
        }
    }

    override public func setGlobalParameter(_ value: String, forKey key: String) {
        destinationOrder.withLock { _ in
            super.setGlobalParameter(value, forKey: key)
            Analytics.setDefaultEventParameters([key: value])
        }
    }

    override public func removeGlobalParameterForKey(_ key: String) {
        destinationOrder.withLock { _ in
            super.removeGlobalParameterForKey(key)
            Analytics.setDefaultEventParameters([key: NSNull()])
        }
    }

    /// Firebase merges what it's given into its defaults, and `NSNull` clears a key, so a
    /// replacement sends the new values plus `NSNull` for each key that's gone.
    static func defaultEventParameters(replacing previous: [String: String],
                                       with globalParameters: [String: String]) -> [String: Any] {
        var update: [String: Any] = globalParameters
        for key in previous.keys where globalParameters[key] == nil {
            update[key] = NSNull()
        }
        return update
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        Analytics.logEvent(name, parameters: nil)
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        Analytics.logEvent(name, parameters: dictionary)
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [AnalyticsParameterScreenName: name + "_page"])
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        let parameters = dictionary.merging([AnalyticsParameterScreenName: name + "_page"]) { _, new in new }
        Analytics.logEvent(AnalyticsEventScreenView, parameters: parameters)
    }

    // MARK: - Structured scope + action API

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        let name = resolveEventName(scope: scope, action: action)
        Analytics.logEvent(name, parameters: nil)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        let name = resolveEventName(scope: scope, action: action)
        Analytics.logEvent(name, parameters: parameters)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        Analytics.logEvent(name, parameters: Self.eventParameters(parameters, numericValue: numericValue))
    }

    /// The parameters to send. A numeric value goes under `value` as a number, which is how
    /// GA4 reads that parameter, and wins over a caller-supplied `value` key.
    static func eventParameters(_ parameters: [String: String], numericValue: Double?) -> [String: Any] {
        var merged: [String: Any] = parameters
        if let numericValue {
            merged[AnalyticsParameterValue] = numericValue
        }
        return merged
    }
}
#endif
