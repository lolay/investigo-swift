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
import os.log
import Synchronization

public final class LolayOSLogTracker: LolayBaseTracker, @unchecked Sendable {
    private let logStorage: Mutex<OSLog>

    public var log: OSLog {
        get { logStorage.withLock { $0 } }
        set { logStorage.withLock { $0 = newValue } }
    }

    public init(bundleIdentifier: String,
                naming: LolayTrackerNamingStrategy = LolayDotNotationNaming(),
                globalScope: LolayTrackerScope? = nil) {
        let className = String(describing: type(of: self))
        self.logStorage = Mutex(OSLog(subsystem: bundleIdentifier, category: className))
        super.init(naming: naming, globalScope: globalScope)
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        write(.info, message("event", name))
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        write(.info, message("event", name, parameters: dictionary))
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        write(.info, message("page", name))
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        write(.info, message("page", name, parameters: dictionary))
    }

    // MARK: - Error logging

    override public func logError(_ error: Error) {
        write(.error, message("error", error.localizedDescription))
    }

    override public func logError(_ error: NSError) {
        write(.error, message("error", error.localizedDescription))
    }

    override public func logException(_ exception: NSException) {
        write(.fault, message("exception", exception.debugDescription))
    }

    // MARK: - Structured scope + action API

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        logEvent(scope: scope, action: action, parameters: [:], numericValue: nil)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        logEvent(scope: scope, action: action, parameters: parameters, numericValue: nil)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        write(.info, message("event", name, parameters: parameters, numericValue: numericValue))
    }

    // MARK: - Formatting

    /// One log line: `<label>=<value>`, then the global parameters merged with the call's own
    /// (keys sorted and quoted, so the same parameters always read the same and a comma in a
    /// value can't pass for a separator), then any numeric value.
    func message(_ label: String, _ value: String,
                 parameters: [String: String] = [:], numericValue: Double? = nil) -> String {
        var line = "\(label)=\(value)"
        let merged = mergedParameters(parameters)
        if !merged.isEmpty {
            let pairs = merged.sorted { $0.key < $1.key }.map { "\(String(reflecting: $0.key)): \(String(reflecting: $0.value))" }
            line += ", parameters=[" + pairs.joined(separator: ", ") + "]"
        }
        if let numericValue {
            line += ", numericValue=\(numericValue)"
        }
        return line
    }

    private func write(_ type: OSLogType, _ message: String) {
        os_log(type, log: log, "%{PUBLIC}@", message)
    }
}
