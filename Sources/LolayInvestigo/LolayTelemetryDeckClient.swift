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

/// The TelemetryDeck calls `LolayTelemetryDeckTracker` makes.
///
/// LolayInvestigo doesn't depend on the TelemetryDeck SDK. The app adds
/// `TelemetryDeck/SwiftSDK` itself, initializes it, and conforms a small type to this
/// protocol that forwards to it.
public protocol LolayTelemetryDeckClient {
    /// Sends a signal. Maps to `TelemetryDeck.signal(_:parameters:floatValue:)`.
    func signal(_ name: String, parameters: [String: String], floatValue: Double?)

    /// Sets the user identifier on later signals. Maps to `TelemetryDeck.updateDefaultUserID(to:)`.
    func updateDefaultUserID(to identifier: String)
}
