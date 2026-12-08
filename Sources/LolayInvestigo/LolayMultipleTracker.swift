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
import Synchronization

/// Forwards every call to each child tracker in order.
///
/// Each call forwards to the children as they were when it started; replacing `trackers`
/// mid-call affects the next call. A fan-out isn't atomic across children, so an event
/// logged while `setGlobalParameters` runs can reach one child before the update and
/// another after it, and two concurrent changes can leave children with different values.
/// Change global parameters and the scope from one place.
public final class LolayMultipleTracker: LolayBaseTracker, @unchecked Sendable {
    private let trackersStorage: Mutex<[LolayTracker]>

    /// Reading or replacing the whole array is atomic. A read-modify-write such as
    /// `trackers.append(_:)` is a separate read and write, so two concurrent ones can lose
    /// an update: change the children from one place, normally at setup.
    public var trackers: [LolayTracker] {
        get { trackersStorage.withLock { $0 } }
        set { trackersStorage.withLock { $0 = newValue } }
    }

    /// Setting it sets the same scope on every current child, since each child names its
    /// own events. Children added later keep their own scope, and a child's scope can still
    /// be set on the child. Like any fan-out, two concurrent sets can leave children with
    /// different values.
    override public var globalScope: LolayTrackerScope? {
        get { super.globalScope }
        set {
            super.globalScope = newValue
            for tracker in trackers {
                var child = tracker
                child.globalScope = newValue
            }
        }
    }

    public init(_ trackers: LolayTracker...) {
        self.trackersStorage = Mutex(trackers)
        super.init()
    }

    // MARK: - Identity & global parameters

    override public func setIdentifier(_ identifier: String) {
        for tracker in trackers {
            tracker.setIdentifier(identifier)
        }
    }

    override public func setVersion(_ version: String) {
        for tracker in trackers {
            tracker.setVersion(version)
        }
    }

    override public func setEmail(_ email: String) {
        for tracker in trackers {
            tracker.setEmail(email)
        }
    }

    override public func setName(_ name: String) {
        for tracker in trackers {
            tracker.setName(name)
        }
    }

    override public func setGlobalParameters(_ globalParameters: [String: String]) {
        super.setGlobalParameters(globalParameters)
        for tracker in trackers {
            tracker.setGlobalParameters(globalParameters)
        }
    }

    override public func setGlobalParameter(_ value: String, forKey key: String) {
        super.setGlobalParameter(value, forKey: key)
        for tracker in trackers {
            tracker.setGlobalParameter(value, forKey: key)
        }
    }

    override public func removeGlobalParameterForKey(_ key: String) {
        super.removeGlobalParameterForKey(key)
        for tracker in trackers {
            tracker.removeGlobalParameterForKey(key)
        }
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        for tracker in trackers {
            tracker.logEvent(name)
        }
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        for tracker in trackers {
            tracker.logEvent(name, withDictionary: dictionary)
        }
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        for tracker in trackers {
            tracker.logPage(name)
        }
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        for tracker in trackers {
            tracker.logPage(name, withDictionary: dictionary)
        }
    }

    // MARK: - Error logging

    override public func logError(_ error: Error) {
        for tracker in trackers {
            tracker.logError(error)
        }
    }

    override public func logError(_ error: NSError) {
        for tracker in trackers {
            tracker.logError(error)
        }
    }

    override public func logException(_ exception: NSException) {
        for tracker in trackers {
            tracker.logException(exception)
        }
    }

    // MARK: - Structured scope + action API (delegated to child trackers)

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        for tracker in trackers {
            tracker.logEvent(scope: scope, action: action)
        }
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        for tracker in trackers {
            tracker.logEvent(scope: scope, action: action, parameters: parameters)
        }
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        for tracker in trackers {
            tracker.logEvent(scope: scope, action: action, parameters: parameters, numericValue: numericValue)
        }
    }
}
