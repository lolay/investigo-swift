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

// These pass without Thread Sanitizer even when a tracker races, since a racing dictionary
// rarely crashes on cue. CI runs them under TSan, which is what catches a regression.
@Suite("Concurrency")
struct LolayConcurrencyTests {
    static let taskCount = 50
    static let callsPerTask = 100

    @Test func globalScopeWritesRaceWithEventNames() async {
        let tracker = LolayBaseTracker(globalScope: "A")
        let names = await withTaskGroup(of: [String].self) { group in
            for task in 0..<Self.taskCount {
                group.addTask {
                    var names: [String] = []
                    for call in 0..<Self.callsPerTask {
                        if (task + call).isMultiple(of: 2) {
                            tracker.globalScope = call.isMultiple(of: 3) ? "A" : "B"
                        } else {
                            names.append(tracker.resolveEventName(scope: "Search", action: "performed"))
                        }
                    }
                    return names
                }
            }
            return await group.reduce(into: []) { $0 += $1 }
        }
        #expect(!names.isEmpty)
        #expect(names.allSatisfy { $0 == "A.Search.performed" || $0 == "B.Search.performed" })
    }

    @Test func multipleTrackerFansOutWhileChildrenAndParametersChange() async {
        let first = RecordingTracker()
        let second = RecordingTracker()
        let multi = LolayMultipleTracker(first, second)

        await withTaskGroup(of: Void.self) { group in
            for task in 0..<Self.taskCount {
                group.addTask {
                    for call in 0..<Self.callsPerTask {
                        multi.logEvent(scope: "Search", action: "performed", parameters: ["call": String(call)])
                        multi.setGlobalParameter(String(call), forKey: "key\(task % 5)")
                        multi.globalScope = call.isMultiple(of: 3) ? "A" : "B"
                        // Same children, new order: every event must still reach both.
                        multi.trackers = call.isMultiple(of: 2) ? [first, second] : [second, first]
                    }
                }
            }
        }

        let expected = Self.taskCount * Self.callsPerTask
        #expect(first.events.count == expected)
        #expect(second.events.count == expected)
        #expect(first.globalParams.keys.sorted() == ["key0", "key1", "key2", "key3", "key4"])
        #expect(first.events.allSatisfy { $0.name == "A.Search.performed" || $0.name == "B.Search.performed" || $0.name == "Search.performed" })
    }

    @Test func trackersCrossIsolationBoundaries() async {
        let recorder = RecordingTracker()
        let tracker: any LolayTracker = LolayMultipleTracker(recorder)
        await Task.detached { tracker.logEvent("detached") }.value
        await MainActor.run { tracker.logEvent("main") }
        #expect(recorder.events.map(\.name).sorted() == ["detached", "main"])
    }
}
