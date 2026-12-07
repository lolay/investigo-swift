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

/// Sends breadcrumbs and errors to Crashlytics through a ``LolayCrashlyticsClient`` the app provides.
///
/// The app configures Firebase (`FirebaseApp.configure()`) before creating the tracker.
public class LolayCrashlyticsTracker: LolayBaseTracker {
    private let client: any LolayCrashlyticsClient

    public init(client: any LolayCrashlyticsClient,
                naming: LolayTrackerNamingStrategy = LolaySnakeCaseNaming(),
                globalScope: LolayTrackerScope? = nil) {
        self.client = client
        super.init(naming: naming, globalScope: globalScope)
    }

    // MARK: - Identity & global parameters

    override public func setIdentifier(_ identifier: String) {
        client.setUserID(identifier)
    }

    override public func setGlobalParameters(_ globalParameters: [String: String]) {
        for (key, value) in globalParameters {
            client.setCustomValue(value, forKey: key)
        }
    }

    override public func setGlobalParameter(_ value: String, forKey key: String) {
        client.setCustomValue(value, forKey: key)
    }

    override public func removeGlobalParameterForKey(_ key: String) {
        client.setCustomValue("", forKey: key)
    }

    // MARK: - Flat string event API

    override public func logEvent(_ name: String) {
        client.log(name)
    }

    override public func logEvent(_ name: String, withDictionary dictionary: [String: String]) {
        client.log(name + " " + dictionary.description)
    }

    // MARK: - Deprecated

    @available(*, deprecated, message: "Use logEvent(scope:action:) with a screen scope instead")
    override public func logPage(_ name: String) {
        client.log(name + "-page")
    }

    @available(*, deprecated, message: "Use logEvent(scope:action:parameters:) with a screen scope instead")
    override public func logPage(_ name: String, withDictionary dictionary: [String: String]) {
        client.log(name + "-page" + " " + dictionary.description)
    }

    // MARK: - Error logging

    override public func logError(_ error: Error) {
        client.record(error: error)
    }

    override public func logError(_ error: NSError) {
        client.record(error: error)
    }

    // MARK: - Structured scope + action API

    override public func logEvent(scope: LolayTrackerScope, action: String) {
        let name = resolveEventName(scope: scope, action: action)
        client.log(name)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String]) {
        let name = resolveEventName(scope: scope, action: action)
        client.log(name + " " + parameters.description)
    }

    override public func logEvent(scope: LolayTrackerScope, action: String,
                                  parameters: [String: String], numericValue: Double?) {
        let name = resolveEventName(scope: scope, action: action)
        if let numericValue {
            client.log(name + " " + parameters.description + " numericValue=\(numericValue)")
        } else {
            client.log(name + " " + parameters.description)
        }
    }
}
