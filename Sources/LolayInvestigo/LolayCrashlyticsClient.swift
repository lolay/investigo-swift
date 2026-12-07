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

/// The Crashlytics calls `LolayCrashlyticsTracker` makes.
///
/// LolayInvestigo doesn't depend on the Firebase SDK. The app adds `firebase-ios-sdk`
/// itself, calls `FirebaseApp.configure()`, and conforms a small type to this protocol
/// that forwards to `Crashlytics.crashlytics()`.
public protocol LolayCrashlyticsClient {
    /// Maps to `Crashlytics.log(_:)`.
    func log(_ message: String)

    /// Maps to `Crashlytics.record(error:)`.
    func record(error: Error)

    /// Maps to `Crashlytics.setCustomValue(_:forKey:)`.
    func setCustomValue(_ value: String, forKey key: String)

    /// Maps to `Crashlytics.setUserID(_:)`.
    func setUserID(_ identifier: String)
}
