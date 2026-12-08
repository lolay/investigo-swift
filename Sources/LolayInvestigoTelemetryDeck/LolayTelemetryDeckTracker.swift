//
//  Copyright © 2026 Lolay, Inc.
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
import LolayInvestigo
import Synchronization
import TelemetryDeck

/// Sends events to TelemetryDeck.
///
/// Safe to call from any thread. Global parameters live behind a lock, and each event
/// merges a snapshot of them before signalling, so the SDK is never called with the
/// lock held.
public final class LolayTelemetryDeckTracker: LolayBaseTracker, @unchecked Sendable {
    private let storedGlobalParameters = Mutex<[String: String]>([:])

    /// The value TelemetryDeck stamps on every signal as `isTestMode`, read back from
    /// the SDK configuration after any override. Maps to the SDK's `testMode`.
    ///
    /// TelemetryDeck keeps one global configuration, so the last tracker initialized
    /// wins. Create a single `LolayTelemetryDeckTracker` per process; a second one with
    /// a different value changes what the first one's signals carry.
    public let isTestMode: Bool

    /// - Parameter isTestMode: `nil` keeps TelemetryDeck's default (test mode in Debug,
    ///   live in Release). Pass `true` to mark TestFlight or internal builds as test
    ///   traffic, or `false` to force live signals from a Debug build. Maps to the SDK's
    ///   `testMode`.
    public init(appID: String,
                naming: LolayTrackerNamingStrategy = LolayDotNotationNaming(),
                globalScope: LolayTrackerScope? = nil,
                isTestMode: Bool? = nil) {
        let config = TelemetryDeck.Config(appID: appID)
        if let isTestMode {
            config.testMode = isTestMode
        }
        self.isTestMode = config.testMode
        super.init(naming: naming, globalScope: globalScope)
        TelemetryDeck.initialize(config: config)
    }

    // MARK: - Identity

    override public func setIdentifier(_ identifier: String) {
        // TelemetryDeck keeps the default user in an unguarded property that it reads on the
        // main queue as it processes each signal, so write it there too. Signals queue onto
        // main the same way, so ones logged after this call still carry the new identifier.
        DispatchQueue.main.async {
            TelemetryDeck.updateDefaultUserID(to: identifier)
        }
    }

    // MARK: - Global parameters

    override public func setGlobalParameters(_ globalParameters: [String: String]) {
        storedGlobalParameters.withLock { $0 = globalParameters }
    }

    override public func setGlobalParameter(_ value: String, forKey key: String) {
        storedGlobalParameters.withLock { $0[key] = value }
    }

    override public func removeGlobalParameterForKey(_ key: String) {
        storedGlobalParameters.withLock { _ = $0.removeValue(forKey: key) }
    }

    func mergedParameters(_ parameters: [String: String] = [:]) -> [String: String] {
        let globals = storedGlobalParameters.withLock { $0 }
        return globals.merging(parameters) { _, perEvent in perEvent }
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        TelemetryDeck.signal(name, parameters: mergedParameters())
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        TelemetryDeck.signal(name, parameters: mergedParameters(dictionary))
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        TelemetryDeck.signal(name + ".page", parameters: mergedParameters())
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        TelemetryDeck.signal(name + ".page", parameters: mergedParameters(dictionary))
    }

    // MARK: - Error logging

    override public func logError(_ error: Error) {
        TelemetryDeck.signal("error", parameters: mergedParameters([
            "errorDescription": error.localizedDescription
        ]))
    }

    override public func logError(_ error: NSError) {
        TelemetryDeck.signal("error", parameters: mergedParameters([
            "errorDomain": error.domain,
            "errorCode": String(error.code),
            "errorDescription": error.localizedDescription
        ]))
    }

    override public func logException(_ exception: NSException) {
        var params: [String: String] = ["exceptionName": exception.name.rawValue]
        if let reason = exception.reason {
            params["exceptionReason"] = reason
        }
        TelemetryDeck.signal("exception", parameters: mergedParameters(params))
    }

    // MARK: - Structured scope + action API

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        let name = resolveEventName(scope: scope, action: action)
        TelemetryDeck.signal(name, parameters: mergedParameters())
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        let name = resolveEventName(scope: scope, action: action)
        TelemetryDeck.signal(name, parameters: mergedParameters(parameters))
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        if let numericValue {
            TelemetryDeck.signal(name, parameters: mergedParameters(parameters), floatValue: numericValue)
        } else {
            TelemetryDeck.signal(name, parameters: mergedParameters(parameters))
        }
    }
}
