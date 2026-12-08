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
import FirebaseCrashlytics
import LolayInvestigo
import Synchronization

public final class LolayCrashlyticsTracker: LolayBaseTracker, @unchecked Sendable {
    // Holds each global parameter change across both the stored copy and the SDK call, so
    // two concurrent changes reach Crashlytics in the order they were stored. It guards
    // nothing else, and Crashlytics never calls back into the tracker.
    private let destinationOrder = Mutex(())

    override public init(naming: LolayTrackerNamingStrategy = LolaySnakeCaseNaming(),
                         globalScope: LolayTrackerScope? = nil) {
        super.init(naming: naming, globalScope: globalScope)
    }

    // MARK: - Identity & global parameters

    override public func setIdentifier(_ identifier: String) {
        Crashlytics.crashlytics().setUserID(identifier)
    }

    // Custom keys go on every crash and non-fatal report, where the console filters on them.
    // Log lines are breadcrumbs inside a report, so they don't repeat them.
    override public func setGlobalParameters(_ globalParameters: [String: String]) {
        destinationOrder.withLock { _ in
            let previous = exchangeGlobalParameters(globalParameters)
            let crashlytics = Crashlytics.crashlytics()
            for key in previous.keys where globalParameters[key] == nil {
                crashlytics.setCustomValue(nil, forKey: key)
            }
            crashlytics.setCustomKeysAndValues(globalParameters)
        }
    }

    override public func setGlobalParameter(_ value: String, forKey key: String) {
        destinationOrder.withLock { _ in
            super.setGlobalParameter(value, forKey: key)
            Crashlytics.crashlytics().setCustomValue(value, forKey: key)
        }
    }

    override public func removeGlobalParameterForKey(_ key: String) {
        destinationOrder.withLock { _ in
            super.removeGlobalParameterForKey(key)
            // nil removes the key; an empty string would leave it on every report with no value.
            Crashlytics.crashlytics().setCustomValue(nil, forKey: key)
        }
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        Crashlytics.crashlytics().log(name)
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        Crashlytics.crashlytics().log(name + " " + Self.formatted(dictionary))
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        Crashlytics.crashlytics().log(name + "-page")
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        Crashlytics.crashlytics().log(name + "-page" + " " + Self.formatted(dictionary))
    }

    // MARK: - Error logging

    override public func logError(_ error: Error) {
        Crashlytics.crashlytics().record(error: error)
    }

    override public func logError(_ error: NSError) {
        Crashlytics.crashlytics().record(error: error)
    }

    /// Records a caught `NSException` as a non-fatal event. The call stack is attached,
    /// since without it every exception with the same name groups into one issue.
    override public func logException(_ exception: NSException) {
        let model = ExceptionModel(name: exception.name.rawValue, reason: exception.reason ?? "")
        model.stackTrace = Self.callStackAddresses(of: exception).map { StackFrame(address: $0.uintValue) }
        Crashlytics.crashlytics().record(exceptionModel: model)
    }

    /// The exception's own call stack, or the current one when it was never raised and has none.
    static func callStackAddresses(of exception: NSException) -> [NSNumber] {
        let own = exception.callStackReturnAddresses
        return own.isEmpty ? Thread.callStackReturnAddresses : own
    }

    // MARK: - Structured scope + action API

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        let name = resolveEventName(scope: scope, action: action)
        Crashlytics.crashlytics().log(name)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        let name = resolveEventName(scope: scope, action: action)
        Crashlytics.crashlytics().log(name + " " + Self.formatted(parameters))
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        if let numericValue {
            Crashlytics.crashlytics().log(name + " " + Self.formatted(parameters) + " numericValue=\(numericValue)")
        } else {
            Crashlytics.crashlytics().log(name + " " + Self.formatted(parameters))
        }
    }

    // MARK: - Formatting

    /// Formats parameters like `Dictionary.description`, but with the keys sorted so the same
    /// event produces the same log text on every launch.
    static func formatted(_ parameters: [String: String]) -> String {
        if parameters.isEmpty { return "[:]" }
        let pairs = parameters
            .sorted { $0.key < $1.key }
            .map { "\(String(reflecting: $0.key)): \(String(reflecting: $0.value))" }
        return "[" + pairs.joined(separator: ", ") + "]"
    }
}
