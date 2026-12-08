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
import Testing
import LolayInvestigo
@testable import LolayInvestigoFirebase

@Suite("LolayCrashlyticsTracker")
struct LolayCrashlyticsTrackerTests {
    enum TestError: Error {
        case test
    }

    @Test func defaultNamingIsSnakeCase() {
        let tracker = LolayCrashlyticsTracker()
        let name = tracker.resolveEventName(scope: "Search", action: "performed")
        #expect(name == "search_performed")
    }

    @Test func customDotNotationNaming() {
        let tracker = LolayCrashlyticsTracker(naming: LolayDotNotationNaming())
        let name = tracker.resolveEventName(scope: "Search", action: "performed")
        #expect(name == "Search.performed")
    }

    @Test func globalScopePrefixesEventName() {
        let tracker = LolayCrashlyticsTracker(globalScope: "App")
        let name = tracker.resolveEventName(scope: "Search", action: "performed")
        #expect(name == "app_search_performed")
    }

    @Test func properties() {
        let tracker = LolayCrashlyticsTracker()
        tracker.setIdentifier("1")
        tracker.setEmail("noreply@lolay.com")
        tracker.setName("Some Name")
        tracker.setGlobalParameter("1", forKey: "A")
        tracker.setGlobalParameters(["B": "2", "C": "3"])
        tracker.removeGlobalParameterForKey("A")
    }

    @Test func flatEvents() {
        let tracker = LolayCrashlyticsTracker()
        tracker.logEvent("Name Only")
        tracker.logEvent("With Dictionary", withDictionary: ["A": "1"])
    }

    @Test func pages() {
        let tracker = LolayCrashlyticsTracker()
        tracker.logPage("Name Only")
        tracker.logPage("With Dictionary", withDictionary: ["A": "1"])
    }

    @Test func errors() {
        let tracker = LolayCrashlyticsTracker()
        tracker.logError(TestError.test)
        tracker.logError(NSError(domain: "NSError", code: 0))
    }

    @Test func exceptions() {
        let tracker = LolayCrashlyticsTracker()
        tracker.logException(NSException(name: .genericException, reason: "Something broke", userInfo: nil))
        tracker.logException(NSException(name: .genericException, reason: nil, userInfo: nil))
    }

    @Test func anExceptionThatWasNeverRaisedUsesTheCurrentCallStack() {
        let exception = NSException(name: .genericException, reason: "Never raised", userInfo: nil)
        #expect(exception.callStackReturnAddresses.isEmpty)
        #expect(!LolayCrashlyticsTracker.callStackAddresses(of: exception).isEmpty)
    }

    @Test func parametersEscapeLikeADictionary() {
        let parameters = ["k": "say \"hi\"\nbye"]
        #expect(LolayCrashlyticsTracker.formatted(parameters) == parameters.description)
    }

    @Test func parametersFormatWithSortedKeys() {
        let text = LolayCrashlyticsTracker.formatted(["b": "2", "a": "1", "c": "3"])
        #expect(text == #"["a": "1", "b": "2", "c": "3"]"#)
    }

    @Test func emptyParametersFormatLikeADictionary() {
        #expect(LolayCrashlyticsTracker.formatted([:]) == "[:]")
    }

    @Test func oneParameterFormatsLikeADictionary() {
        #expect(LolayCrashlyticsTracker.formatted(["A": "1"]) == ["A": "1"].description)
    }

    @Test func structuredEvents() {
        let tracker = LolayCrashlyticsTracker()
        tracker.logEvent(scope: "Search", action: "performed")
        tracker.logEvent(scope: "Search", action: "performed", parameters: ["type": "keyword"])
        tracker.logEvent(scope: "Search", action: "performed",
                         parameters: ["type": "keyword"], numericValue: 42)
    }
}
