import XCTest
@_spi(Face) import RRMobileRecorder

/// The Objective-C face (feature spec 014, rules 12 to 14; specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk).
final class FaceTests: XCTestCase {
    func testTheFaceIsFoundByItsNameAndAnswersTheSelectorsItsCallerKnows() throws {
        let type = try XCTUnwrap(NSClassFromString("RRMobileRecorderFaceImpl") as? NSObject.Type)
        let face = type.init()
        let description = try XCTUnwrap(objc_getProtocol("RRMobileRecorderFace"))
        XCTAssertTrue(face.conforms(to: description))
        for name in [
            "face", "version", "record:process:emit:error:", "setScreenName:", "addCustomEvent:payload:", "addAnnotation:text:",
            "takeFullSnapshot:", "recordWebView:options:", "join:recordingChanged:treeWanted:",
            "starting:appVersion:appBuild:start:",
        ] {
            XCTAssertTrue(face.responds(to: NSSelectorFromString(name)), name)
        }
        XCTAssertEqual((face as? RecorderFace)?.face, 1)
        XCTAssertEqual((face as? RecorderFace)?.version, RRMobile.version)
    }

    func testAValueOfObjectiveCIsReadAsJSON() throws {
        let parsed = try JSONSerialization.jsonObject(with: Data(#"{"a":true,"b":1,"c":1.5,"d":null,"e":["x",false],"f":{"g":0}}"#.utf8))
        XCTAssertEqual(
            FaceValues.json(parsed),
            ["a": true, "b": 1, "c": 1.5, "d": nil, "e": ["x", false], "f": ["g": 0]]
        )
        XCTAssertEqual(FaceValues.json(nil), .null)
        XCTAssertEqual(FaceValues.json(NSNumber(value: Int8(1))), true, "a number of the type of BOOL is a boolean")
        XCTAssertEqual(FaceValues.json(Date()), .null, "a value JSON has no form for")
    }

    func testAnEventCrossesAsADictionary() throws {
        let event = Event(type: 5, data: ["tag": "t", "payload": ["n": 2, "half": 0.5, "on": true, "none": nil]], timestamp: 1_700_000_000_123)
        let map = FaceValues.event(event)
        XCTAssertEqual(map["type"] as? Int, 5)
        XCTAssertEqual(map["timestamp"] as? Int64, 1_700_000_000_123)
        let payload = try XCTUnwrap((map["data"] as? [String: Any])?["payload"] as? [String: Any])
        XCTAssertEqual(String(cString: try XCTUnwrap(payload["n"] as? NSNumber).objCType), "q", "a whole number is an integer")
        XCTAssertEqual(payload["half"] as? Double, 0.5)
        XCTAssertTrue(FaceValues.isBool(try XCTUnwrap(payload["on"] as? NSNumber)))
        XCTAssertTrue(payload["none"] is NSNull)
        XCTAssertEqual(FaceValues.json(map["data"]), event.data)
    }

    func testOptionsThatAreNotGivenKeepTheirDefaults() {
        let options = FaceValues.recordOptions([:], error: nil)
        XCTAssertNil(options.errorHandler)
        XCTAssertNil(options.checkoutEveryNth)
        XCTAssertTrue(options.maskAllInputs)
        XCTAssertEqual(options.maskTextKeywords, RecordOptions.builtInKeywords)
        XCTAssertEqual(options.maskTextPatterns.count, RecordOptions.builtInPatterns.count)
        XCTAssertEqual(options.sampling.touchMove, 50)
        XCTAssertEqual(options.inlineIconSize, 36)
    }

    func testEveryOptionThatIsDataIsRead() {
        let options = FaceValues.recordOptions([
            "checkoutEveryNth": 200,
            "checkoutEveryNms": 60000,
            "maskAllInputs": false,
            "maskInputOptions": ["email": true, "text": false, "unknown": true],
            "maskTextKeywords": ["iban"],
            "maskTextPatterns": [["pattern": "[a-z]+", "flags": "i"]],
            "blockSelector": ["ad", ["pattern": "^promo-", "flags": ""]],
            "ignoreSelector": ["search"],
            "maskTextSelector": [["pattern": "name$", "flags": "m"]],
            "includePii": true,
            "inlineIconSize": 0,
            "sampling": [
                "touchMove": NSNull(), "touchMoveCallback": 250, "touchInteraction": true,
                "touchInteractions": ["Focus": false], "scroll": 10, "input": "last", "mutation": 20,
            ],
        ], error: nil)
        XCTAssertEqual(options.checkoutEveryNth, 200)
        XCTAssertEqual(options.checkoutEveryNms, 60000)
        XCTAssertFalse(options.maskAllInputs)
        XCTAssertEqual(options.maskInputOptions, [.email: true, .text: false])
        XCTAssertEqual(options.maskTextKeywords, ["iban"])
        XCTAssertEqual(options.maskTextPatterns.map(\.pattern), ["[a-z]+"])
        XCTAssertEqual(options.maskTextPatterns.first?.options, .caseInsensitive)
        XCTAssertEqual(options.blockSelector.count, 2)
        XCTAssertEqual(options.ignoreSelector.count, 1)
        XCTAssertEqual(options.maskTextSelector.count, 1)
        XCTAssertTrue(options.includePii)
        XCTAssertEqual(options.inlineIconSize, 0)
        XCTAssertNil(options.sampling.touchMove)
        XCTAssertEqual(options.sampling.touchMoveCallback, 250)
        XCTAssertEqual(options.sampling.touchInteractions, [.focus: false])
        XCTAssertEqual(options.sampling.scroll, 10)
        XCTAssertEqual(options.sampling.mutation, 20)
        if case .last = options.sampling.input {} else { XCTFail("input sampling") }
    }

    func testAPatternTheSystemDoesNotTakeIsReportedAndMatchesEverything() {
        let reports = Reports()
        let options = FaceValues.recordOptions([
            "maskTextPatterns": [["pattern": "(", "flags": ""], ["pattern": "ok", "flags": ""]],
            "blockSelector": [["pattern": "[", "flags": ""]],
        ], error: { reports.add($0) })
        // A pattern that cannot be made cannot say what is safe: one that matches every text stands in its place.
        XCTAssertEqual(options.maskTextPatterns.map(\.pattern), ["(?s).*", "ok"])
        for text in ["any text", ""] {
            XCTAssertNotNil(options.maskTextPatterns[0].firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)))
        }
        guard case .regex(let block)? = options.blockSelector.first else { return XCTFail("the selector was left out") }
        XCTAssertNotNil(block.firstMatch(in: "checkout-total", range: NSRange(location: 0, length: 14)))
        XCTAssertEqual(reports.all.count, 2)
        XCTAssertTrue(reports.all.allSatisfy { $0.contains("NSRegularExpression") && !$0.contains("(") && !$0.contains("[\"") })
        options.errorHandler?(RRMobileError.alreadyRecording)
        XCTAssertEqual(reports.all.last, RRMobileError.alreadyRecording.description)
    }

    func testAnAnnotationIsNamedByItsType() {
        XCTAssertEqual(FaceValues.annotation("caption", text: nil), .caption(nil))
        XCTAssertEqual(FaceValues.annotation("timelineMarker", text: "Paid"), .timelineMarker("Paid"))
        XCTAssertNil(FaceValues.annotation("other", text: "x"))
    }

    func testTheCallersEventProcessorIsAPluginThatChangesOrKeepsAnEvent() throws {
        let given = Event(type: 5, data: ["tag": "t", "payload": ["n": 2]], timestamp: 1_700_000_000_123)
        // The block returns the event to go on with.
        let changing = FaceValues.processor { map in
            var data = map["data"] as? [String: Any] ?? [:]
            data["seen"] = true
            return ["type": map["type"] as Any, "data": data, "timestamp": map["timestamp"] as Any]
        }
        XCTAssertEqual(changing.name, FaceValues.processorName)
        XCTAssertNil(changing.observer)
        let changed = try XCTUnwrap(changing.eventProcessor)(given)
        XCTAssertEqual(changed, Event(type: 5, data: ["tag": "t", "payload": ["n": 2], "seen": true], timestamp: 1_700_000_000_123))
        // Nil keeps the event it was given.
        let keeping = FaceValues.processor { _ in nil }
        XCTAssertEqual(try XCTUnwrap(keeping.eventProcessor)(given), given)
        // What is no event is an error, which the recorder reports, keeping the event.
        let breaking = FaceValues.processor { _ in ["type": "five"] }
        XCTAssertThrowsError(try XCTUnwrap(breaking.eventProcessor)(given))
        XCTAssertNil(FaceValues.event(["type": 5, "data": ["a": 1]]), "no timestamp")
        XCTAssertNil(FaceValues.event(["type": 5, "data": [1], "timestamp": 1]), "data that is no dictionary")
    }

    func testRecordOffTheMainThreadReportsAndStartsNothing() {
        let done = expectation(description: "reported")
        let reports = Reports()
        DispatchQueue.global().async {
            let stop = RecorderFaceImpl().record([:], process: nil, emit: { _, _ in }, error: { reports.add($0) })
            XCTAssertNil(stop)
            done.fulfill()
        }
        wait(for: [done], timeout: 5)
        XCTAssertEqual(reports.all, [RRMobileError.notOnMainThread.description])
    }
}

private final class Reports: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []

    var all: [String] {
        lock.lock()
        defer { lock.unlock() }
        return items
    }

    func add(_ item: String) {
        lock.lock()
        items.append(item)
        lock.unlock()
    }
}
