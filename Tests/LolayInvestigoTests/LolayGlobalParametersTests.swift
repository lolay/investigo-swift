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
import Testing
@testable import LolayInvestigo

@Suite("Global parameters")
struct LolayGlobalParametersTests {
    @Test func setGlobalParametersReplacesTheWholeSet() {
        let tracker = LolayBaseTracker()
        tracker.setGlobalParameter("JR", forKey: "GARY")
        tracker.setGlobalParameters(["PLAN": "pro"])
        #expect(tracker.globalParameters == ["PLAN": "pro"])
    }

    @Test func setAndRemoveOneParameter() {
        let tracker = LolayBaseTracker()
        tracker.setGlobalParameters(["PLAN": "pro"])
        tracker.setGlobalParameter("JR", forKey: "GARY")
        tracker.setGlobalParameter("SR", forKey: "GARY")
        tracker.removeGlobalParameterForKey("PLAN")
        #expect(tracker.globalParameters == ["GARY": "SR"])
    }

    @Test func eventParameterWinsOverGlobal() {
        let tracker = LolayBaseTracker()
        tracker.setGlobalParameters(["GARY": "JR", "PLAN": "pro"])
        #expect(tracker.mergedParameters(["GARY": "SR"]) == ["GARY": "SR", "PLAN": "pro"])
        #expect(tracker.mergedParameters() == ["GARY": "JR", "PLAN": "pro"])
    }

    @Test func exchangeReturnsWhatItReplaced() {
        let tracker = LolayBaseTracker()
        tracker.setGlobalParameters(["GARY": "JR"])
        let previous = tracker.exchangeGlobalParameters(["PLAN": "pro"])
        #expect(previous == ["GARY": "JR"])
        #expect(tracker.globalParameters == ["PLAN": "pro"])
    }

    @Test func multipleTrackerKeepsItsOwnCopyAndForwards() {
        let child = RecordingTracker()
        let multi = LolayMultipleTracker(child)
        multi.setGlobalParameters(["GARY": "JR"])
        multi.setGlobalParameter("pro", forKey: "PLAN")
        #expect(multi.globalParameters == ["GARY": "JR", "PLAN": "pro"])
        #expect(child.globalParams == ["GARY": "JR", "PLAN": "pro"])
    }

    @Test func osLogLinesCarryGlobalParameters() {
        let tracker = LolayOSLogTracker(bundleIdentifier: "com.lolay.test")
        tracker.setGlobalParameter("JR", forKey: "GARY")

        #expect(tracker.message("event", "Search.performed") == "event=Search.performed, parameters=[\"GARY\": \"JR\"]")
        #expect(tracker.message("page", "Home") == "page=Home, parameters=[\"GARY\": \"JR\"]")
        #expect(tracker.message("error", "boom") == "error=boom, parameters=[\"GARY\": \"JR\"]")
        #expect(tracker.message("event", "Index.snapshot", parameters: ["b": "2", "a": "1"], numericValue: 3)
            == "event=Index.snapshot, parameters=[\"GARY\": \"JR\", \"a\": \"1\", \"b\": \"2\"], numericValue=3.0")
        #expect(tracker.message("event", "x", parameters: ["GARY": "SR"]) == "event=x, parameters=[\"GARY\": \"SR\"]")
    }

    @Test func osLogQuotesValuesSoACommaCantForgeAParameter() {
        let tracker = LolayOSLogTracker(bundleIdentifier: "com.lolay.test")
        #expect(tracker.message("event", "x", parameters: ["q": "a, b: c"])
            == "event=x, parameters=[\"q\": \"a, b: c\"]")
    }

    @Test func osLogLineWithoutParameters() {
        let tracker = LolayOSLogTracker(bundleIdentifier: "com.lolay.test")
        #expect(tracker.message("event", "Search.performed") == "event=Search.performed")
    }
}
