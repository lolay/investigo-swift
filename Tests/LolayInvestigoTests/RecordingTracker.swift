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
import Synchronization
@testable import LolayInvestigo

struct RecordedEvent: Equatable {
    let name: String
    let parameters: [String: String]
    let numericValue: Double?
}

struct RecordedError: Equatable {
    let description: String
    let domain: String?
    let code: Int?
}

/// Records every call. Thread-safe like the trackers it stands in for, so the
/// concurrency tests can hammer it from many tasks.
final class RecordingTracker: LolayBaseTracker, @unchecked Sendable {
    struct State {
        var events: [RecordedEvent] = []
        var pages: [RecordedEvent] = []
        var errors: [RecordedError] = []
        var exceptions: [String] = []
        var identifiers: [String] = []
        var versions: [String] = []
        var emails: [String] = []
        var names: [String] = []
        var globalParams: [String: String] = [:]
    }

    private let state = Mutex(State())

    var events: [RecordedEvent] { state.withLock { $0.events } }
    var pages: [RecordedEvent] { state.withLock { $0.pages } }
    var errors: [RecordedError] { state.withLock { $0.errors } }
    var exceptions: [String] { state.withLock { $0.exceptions } }
    var identifiers: [String] { state.withLock { $0.identifiers } }
    var versions: [String] { state.withLock { $0.versions } }
    var emails: [String] { state.withLock { $0.emails } }
    var names: [String] { state.withLock { $0.names } }
    var globalParams: [String: String] { state.withLock { $0.globalParams } }

    override func setIdentifier(_ identifier: String) {
        state.withLock { $0.identifiers.append(identifier) }
    }

    override func setVersion(_ version: String) {
        state.withLock { $0.versions.append(version) }
    }

    override func setEmail(_ email: String) {
        state.withLock { $0.emails.append(email) }
    }

    override func setName(_ name: String) {
        state.withLock { $0.names.append(name) }
    }

    override func setGlobalParameters(_ globalParameters: [String: String]) {
        state.withLock { $0.globalParams = globalParameters }
    }

    override func setGlobalParameter(_ value: String, forKey key: String) {
        state.withLock { $0.globalParams[key] = value }
    }

    override func removeGlobalParameterForKey(_ key: String) {
        state.withLock { _ = $0.globalParams.removeValue(forKey: key) }
    }

    override func logEvent(_ name: String) {
        recordEvent(RecordedEvent(name: name, parameters: [:], numericValue: nil))
    }

    override func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        recordEvent(RecordedEvent(name: name, parameters: dictionary, numericValue: nil))
    }

    override func logPage(_ name: String) {
        let page = RecordedEvent(name: name, parameters: [:], numericValue: nil)
        state.withLock { $0.pages.append(page) }
    }

    override func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        let page = RecordedEvent(name: name, parameters: dictionary, numericValue: nil)
        state.withLock { $0.pages.append(page) }
    }

    override func logError(_ error: Error) {
        let recorded = RecordedError(description: error.localizedDescription, domain: nil, code: nil)
        state.withLock { $0.errors.append(recorded) }
    }

    override func logError(_ error: NSError) {
        let recorded = RecordedError(description: error.localizedDescription, domain: error.domain, code: error.code)
        state.withLock { $0.errors.append(recorded) }
    }

    override func logException(_ exception: NSException) {
        let name = exception.name.rawValue
        state.withLock { $0.exceptions.append(name) }
    }

    override func logEvent(scope: LolayTrackerScope, action: String) {
        let name = resolveEventName(scope: scope, action: action)
        recordEvent(RecordedEvent(name: name, parameters: [:], numericValue: nil))
    }

    override func logEvent(scope: LolayTrackerScope, action: String, parameters: [String: String]) {
        let name = resolveEventName(scope: scope, action: action)
        recordEvent(RecordedEvent(name: name, parameters: parameters, numericValue: nil))
    }

    override func logEvent(scope: LolayTrackerScope, action: String, parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        recordEvent(RecordedEvent(name: name, parameters: parameters, numericValue: numericValue))
    }

    private func recordEvent(_ event: RecordedEvent) {
        state.withLock { $0.events.append(event) }
    }
}
