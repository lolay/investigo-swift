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

/// The Firebase Analytics calls `LolayFirebaseTracker` makes.
///
/// LolayInvestigo doesn't depend on the Firebase SDK. The app adds `firebase-ios-sdk`
/// itself, calls `FirebaseApp.configure()`, and conforms a small type to this protocol
/// that forwards to `Analytics`.
public protocol LolayFirebaseAnalyticsClient {
    /// Maps to `Analytics.logEvent(_:parameters:)`.
    func logEvent(_ name: String, parameters: [String: String]?)

    /// Maps to `Analytics.setUserProperty(_:forName:)`. A `nil` value clears the property.
    func setUserProperty(_ value: String?, forName name: String)

    /// Maps to `Analytics.setUserID(_:)`.
    func setUserID(_ identifier: String)
}
