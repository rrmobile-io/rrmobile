import CryptoKit
import SwiftUI
import WebKit
import XCTest
@testable import RRMobileRecorder

/// Web view recording with a real `WKWebView` (feature 004, specs/platforms/ios.md#web-views). The
/// pages are given as text, and a script that stands in for rrweb is given as a `data:` URL, so nothing
/// is loaded from the network. The stand-in keeps the options it is started with and emits a meta event
/// and a snapshot.
@MainActor
final class WebViewTests: XCTestCase {
    private static let shop = URL(string: "https://shop.example.com/cart")!
    private static let rrweb = """
    window.rrwebRecord = { record: function (o) {
      window.__rrm = o;
      window.__starts = (window.__starts || 0) + 1;
      o.emit({ type: 4, data: { href: location.href, width: 300, height: 200 }, timestamp: 1 });
      o.emit({ type: 2, data: { node: { type: 0, id: 1, childNodes: [
        { type: 2, id: 2, tagName: 'img', attributes: { id: 'logo', src: 'https://shop.example.com/a.png?token=1', srcset: 'data:image/png;base64,AAAA 2x' }, childNodes: [] },
        { type: 2, id: 3, tagName: 'img', attributes: { src: 'blob:https://shop.example.com/1', style: 'background: url("data:image/png;base64,BBBB") no-repeat' }, childNodes: [] },
        { type: 2, id: 4, tagName: 'a', attributes: { href: 'data:text/plain,hello' }, childNodes: [] }
      ] }, initialOffset: { left: 0, top: 0 } }, timestamp: 2 });
      return function () { window.__stops = (window.__stops || 0) + 1; };
    } };
    """
    private static let page = """
    <!doctype html><html><head><title>Cart</title></head><body>
    <p id="card-number">4111 1111</p><p id="plain">Hello there</p><p class="rr-mask"><span id="inside">In a mask</span></p>
    <p id="iban" class="rrm-unmask">DE00</p>
    <input id="name" type="text" value="Ada"><input id="mail" type="email" value="a@example.com">
    <input id="pin" type="password" value="1234"><input id="shown" type="text" class="rrm-unmask" value="x">
    <div id="ad-top">ad</div><div data-testid="secret" id="other">s</div><div id="ad-not" data-testid="plain-2">n</div>
    </body></html>
    """

    private var session: Recorder.Session!
    private var events: Calls!
    private var errors: Calls!
    private var webViews: [WKWebView] = []
    private var windows: [UIWindow] = []

    /// The tests that need no page in a web view. On the GitHub runner the first web views of a run stay
    /// blank for minutes, so the tests that show a page and run first fail there, and pass on a Mac. Until
    /// that is solved, test.sh skips the others on GitHub Actions (RRMOBILE_SKIP_WEB_PAGES); they run
    /// everywhere else.
    private static let needNoPage: Set<String> = [
        "testACallThatCannotBeFollowedIsReportedToTheNextRecording",
        "testARecordedWebViewIsAWebWireframeAndAnyOtherAPlaceholder",
        "testAWebViewInABlockedSwiftUIViewIsFoundAsBlocked",
    ]

    override func setUpWithError() throws {
        try super.setUpWithError()
        // name is "-[RRMobileRecorderTests.WebViewTests testName]".
        let test = String(name.split(separator: " ").last?.dropLast() ?? "")
        if ProcessInfo.processInfo.environment["RRMOBILE_SKIP_WEB_PAGES"] != nil, !WebViewTests.needNoPage.contains(test) {
            throw XCTSkip("Skipped on GitHub Actions: the runner leaves the first web views of a run blank for minutes")
        }
    }

    override func tearDown() {
        if let session { WebViewRegistry.shared.recordingStopped(session) }
        webViews.forEach { WebViewRegistry.shared.stop($0) }
        webViews = []
        windows.forEach { $0.isHidden = true }
        windows = []
        session = nil
        super.tearDown()
    }

    // MARK: Helpers

    /// A recording that holds no UI: its pipeline has its first snapshot, so it lets events through.
    private func record(_ change: (inout RecordOptions) -> Void = { _ in }) {
        let events = Calls()
        let errors = Calls()
        var options = RecordOptions(errorHandler: { errors.add("\($0)") })
        change(&options)
        let session = Recorder.Session(token: -1, options: options, emit: { _, _ in }, onStop: nil)
        let pipeline = Pipeline(options: options) { event, _ in events.add(event.json()) }
        pipeline.snapshot(Node(id: IDStore.root, type: .root, frame: CGRect(x: 0, y: 0, width: 390, height: 844)), meta: [:], timestamp: 1, isCheckout: false)
        events.clear()
        session.pipeline = pipeline
        self.session = session
        self.events = events
        self.errors = errors
        WebViewRegistry.shared.recordingStarted(session)
    }

    /// What the end of a reading does: one that found these web views in a blocked view, and those outside any.
    private func read(blocked: [WKWebView] = [], open: [WKWebView] = []) {
        var found: [ObjectIdentifier: Bool] = [:]
        for webView in open { found[ObjectIdentifier(webView)] = false }
        for webView in blocked { found[ObjectIdentifier(webView)] = true }
        WebViewRegistry.shared.afterRead(session, found: found)
    }

    private func script(_ source: String = WebViewTests.rrweb) -> (url: String, integrity: String) {
        let data = Data(source.utf8)
        let hash = Data(SHA384.hash(data: data)).base64EncodedString()
        return ("data:text/javascript;base64," + data.base64EncodedString(), "sha384-" + hash)
    }

    private func options(_ origins: [String] = ["https://shop.example.com"], keepDataUrls: Bool = false) -> WebViewOptions {
        let script = script()
        return WebViewOptions(allowedOrigins: origins, scriptUrl: script.url, scriptIntegrity: script.integrity, keepDataUrls: keepDataUrls)
    }

    private func webView(_ configuration: WKWebViewConfiguration = WKWebViewConfiguration()) -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 200), configuration: configuration)
        webViews.append(webView)
        return webView
    }

    /// Waits until `done` is true, and says whether it became true in time. Each test should take less
    /// than 10 seconds, and a page here shows in well under one.
    @discardableResult
    private func wait(_ seconds: TimeInterval = 5, until done: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while !done() {
            if Date() > end { return false }
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
        return true
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private func evaluate(_ webView: WKWebView, _ script: String) -> String {
        var result: String?
        webView.evaluateJavaScript("String((function () { \(script) })())") { value, error in
            result = (value as? String) ?? "error: \(String(describing: error))"
        }
        wait { result != nil }
        return result ?? "no answer"
    }

    /// The payloads of the web page events so far.
    private var web: [JSONValue] {
        events.all.compactMap { text -> JSONValue? in
            guard case .object(let event)? = JSONValue.parse(text), event["type"] == 6, case .object(let data)? = event["data"],
                  data["plugin"] == .string("rrmobile/web@1") else { return nil }
            return data["payload"]
        }
    }

    /// The rrweb event types of the web page events so far, with -1 for `left`.
    private var kinds: [Int] {
        web.map { payload -> Int in
            guard case .object(let fields) = payload else { return -2 }
            if fields["left"] == true { return -1 }
            guard case .object(let event)? = fields["event"], case .number(let type)? = event["type"] else { return -2 }
            return Int(type)
        }
    }

    private func load(_ webView: WKWebView, _ html: String = WebViewTests.page, at url: URL = WebViewTests.shop) {
        webView.loadHTMLString(html, baseURL: url)
    }

    // MARK: A page is recorded

    func testAPageOfAListedOriginIsRecordedWithTheIdOfItsWebView() throws {
        record()
        let webView = webView()
        let handle = RRMobile.recordWebView(webView, options: options())
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        XCTAssertEqual(kinds, [4, 2])
        let id = session.ids.id(for: webView)
        for payload in web {
            guard case .object(let fields) = payload else { return XCTFail("no payload") }
            XCTAssertEqual(fields["id"], .number(Double(id)))
        }
        XCTAssertEqual(errors.all, [])
        // The script's element is gone, and the page has no rrwebRecord of the SDK's.
        XCTAssertEqual(evaluate(webView, "return document.querySelectorAll('script').length + ' ' + (typeof window.rrwebRecord)"), "0 undefined")

        handle.stop()
        XCTAssertTrue(wait { kinds.last == -1 })
        XCTAssertEqual(kinds, [4, 2, -1])
        XCTAssertTrue(wait { evaluate(webView, "return window.__stops") == "1" })
        handle.stop()
        XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
        XCTAssertEqual(webView.configuration.userContentController.userScripts.count, 0)
    }

    func testAPageIsRecordedWheneverARecordingIsActive() {
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        load(webView)
        // No recording: the script waits, and rrweb is not loaded.
        XCTAssertTrue(wait { evaluate(webView, "return document.readyState") == "complete" })
        pause(0.3)
        XCTAssertEqual(evaluate(webView, "return typeof window.__rrm"), "undefined")

        record()
        read()
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        XCTAssertEqual(kinds, [4, 2])

        let first = session!
        WebViewRegistry.shared.recordingStopped(first)
        XCTAssertTrue(wait { evaluate(webView, "return window.__stops") == "1" })

        // The next recording starts rrweb in the same page again, without loading it a second time.
        record()
        read()
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        XCTAssertEqual(evaluate(webView, "return window.__starts"), "2")
    }

    func testAPageOfAnOriginThatIsNotListedRunsNothing() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        load(webView, at: URL(string: "https://other.example.com/")!)
        XCTAssertTrue(wait { evaluate(webView, "return document.readyState") == "complete" })
        pause(0.3)
        XCTAssertEqual(evaluate(webView, "return Object.getOwnPropertySymbols(window).indexOf(Symbol.for('rrmobile.web')) + ' ' + typeof window.__rrm"), "-1 undefined")
        XCTAssertEqual(kinds, [])
        XCTAssertEqual(errors.all, [])
    }

    func testAPageWithNoBaseUrlIsNotRecorded() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        webView.loadHTMLString(WebViewTests.page, baseURL: nil)
        XCTAssertTrue(wait { evaluate(webView, "return document.readyState") == "complete" })
        pause(0.3)
        XCTAssertEqual(evaluate(webView, "return typeof window.__rrm"), "undefined")
        XCTAssertEqual(kinds, [])
    }

    func testAFrameOfThePagesOriginFollowsThePageAndAFrameOfNoListedOriginRunsNothing() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        let html = """
        <!doctype html><html><body><iframe id="same" srcdoc="<p>inside</p>"></iframe>
        <iframe id="other" src="data:text/html,<p>elsewhere</p><script>parent.postMessage(typeof window.webkit + ' ' + Object.getOwnPropertySymbols(window).indexOf(Symbol.for('rrmobile.web')), '*')</script>"></iframe>
        <script>window.addEventListener('message', function (e) { window.__other = e.data; });</script></body></html>
        """
        load(webView, html)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        XCTAssertTrue(wait { evaluate(webView, "return window.__other") != "undefined" })
        // The frame of the same origin has the script, and rrweb runs once, in the page around it.
        XCTAssertEqual(
            evaluate(webView, "var f = document.getElementById('same').contentWindow; return Object.getOwnPropertySymbols(f).indexOf(Symbol.for('rrmobile.web')) >= 0"),
            "true"
        )
        XCTAssertEqual(evaluate(webView, "return window.__starts + ' ' + typeof document.getElementById('same').contentWindow.__rrm"), "1 undefined")
        XCTAssertEqual(evaluate(webView, "return Array.from(document.getElementById('same').contentWindow.location.ancestorOrigins).join(',')"), "https://shop.example.com")
        XCTAssertTrue(evaluate(webView, "return window.__other").hasSuffix(" -1"), "the script ran in a frame of an origin that is not listed")
        XCTAssertEqual(kinds, [4, 2])
        XCTAssertEqual(errors.all, [])
    }

    // MARK: Leaving

    func testAWebViewThatGoesToAnOriginThatIsNotListedLeft() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")

        load(webView, "<p>elsewhere</p>", at: URL(string: "https://other.example.com/")!)
        XCTAssertTrue(wait { evaluate(webView, "return document.body ? document.body.textContent : ''") == "elsewhere" })
        WebViewRegistry.shared.afterLook(session)
        XCTAssertTrue(wait { kinds.last == -1 })
        XCTAssertEqual(kinds, [4, 2, -1])

        // Back on a listed page, it is recorded again.
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 5 }, "errors: \(errors.all)")
        WebViewRegistry.shared.afterLook(session)
        XCTAssertEqual(kinds, [4, 2, -1, 4, 2])
    }

    func testAWebViewThatIsGoneLeft() {
        record()
        autoreleasepool {
            let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 200), configuration: WKWebViewConfiguration())
            RRMobile.recordWebView(webView, options: options())
            read()
            load(webView)
            XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        }
        XCTAssertTrue(wait {
            WebViewRegistry.shared.afterLook(session)
            return kinds.last == -1
        })
        XCTAssertEqual(kinds, [4, 2, -1])
        XCTAssertEqual(WebViewRegistry.shared.recorded.count, 0)
    }

    func testAScriptThatDoesNotMatchItsHashIsReportedAndThePageLeft() {
        record()
        let webView = webView()
        let script = script()
        let other = self.script("window.rrwebRecord = null;")
        RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: ["https://shop.example.com"], scriptUrl: script.url, scriptIntegrity: other.integrity))
        read()
        load(webView)
        XCTAssertTrue(wait { !errors.all.isEmpty && kinds.last == -1 }, "errors: \(errors.all), events: \(kinds)")
        XCTAssertEqual(kinds, [-1])
        XCTAssertEqual(errors.all.count, 1)
        XCTAssertTrue(errors.all[0].hasPrefix("rrmobile: web view: rrweb did not load from data:text/javascript"), errors.all[0])
        XCTAssertEqual(evaluate(webView, "return typeof window.__rrm + ' ' + document.querySelectorAll('script').length"), "undefined 0")
    }

    // MARK: Blocking

    func testTheEventsOfAWebViewWaitForAReadingAndAreDroppedWhenItIsBlocked() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        load(webView)
        XCTAssertTrue(wait { evaluate(webView, "return window.__starts") == "1" })
        pause(0.2)
        XCTAssertEqual(kinds, [], "no reading has said whether the web view is blocked")
        read(blocked: [webView])
        pause(0.2)
        XCTAssertEqual(kinds, [])

        // A reading that does not find the web view keeps what the one before it said.
        read()
        pause(0.2)
        XCTAssertEqual(kinds, [])

        // No longer blocked: what the page emits from now on is recorded. The SDK asks it for no snapshot.
        read(open: [webView])
        XCTAssertEqual(evaluate(webView, "window.__rrm.emit({ type: 3, data: { source: 3, id: 1, x: 0, y: 40 }, timestamp: 3 }); return window.__starts"), "1")
        XCTAssertTrue(wait { kinds.count >= 1 })
        XCTAssertEqual(kinds, [3])

        // Blocked again: it left.
        read(blocked: [webView])
        XCTAssertTrue(wait { kinds.last == -1 })
        XCTAssertEqual(kinds, [3, -1])
    }

    func testEventsThatWaitedAreEmittedWhenTheReadingFindsNoBlock() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        load(webView)
        XCTAssertTrue(wait { evaluate(webView, "return window.__starts") == "1" })
        pause(0.2)
        XCTAssertEqual(kinds, [])
        read()
        XCTAssertTrue(wait { kinds.count >= 2 })
        XCTAssertEqual(kinds, [4, 2])
        XCTAssertEqual(evaluate(webView, "return window.__starts"), "1")
    }

    func testARecordedWebViewIsAWebWireframeAndAnyOtherAPlaceholder() throws {
        let recorded = webView()
        recorded.accessibilityIdentifier = "shop"
        let plain = webView()
        plain.frame = CGRect(x: 0, y: 220, width: 300, height: 100)
        let blocked = webView()
        let cover = UIView(frame: CGRect(x: 0, y: 340, width: 300, height: 200))
        cover.accessibilityIdentifier = "hidden-part"
        cover.addSubview(blocked)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        [recorded, plain, cover].forEach(window.addSubview)
        window.isHidden = false
        windows.append(window)
        RRMobile.recordWebView(recorded, options: options())
        RRMobile.recordWebView(blocked, options: options())

        let ids = IDStore()
        var options = RecordOptions()
        options.blockSelector = ["hidden-part"]
        let reader = TreeReader(options: options, ids: ids, pictures: Pictures())
        let root = try reader.read(key: window, windows: [window])
        func all(_ node: Node) -> [Node] { [node] + node.children.flatMap(all) }
        let nodes = all(root)
        let web = nodes.filter { $0.type == .web }
        XCTAssertEqual(web.map(\.id), [ids.id(for: recorded)])
        XCTAssertEqual(web.first?.frame, CGRect(x: 0, y: 0, width: 300, height: 200))
        XCTAssertEqual(web.first?.identifier, "shop")
        XCTAssertEqual(web.first?.children.count, 0)
        XCTAssertEqual(nodes.filter { $0.type == .placeholder }.map(\.label), ["web", "blocked"])
        XCTAssertEqual(reader.webViews, [ObjectIdentifier(recorded): false, ObjectIdentifier(blocked): true])

        // Once its pages are not recorded any more, it is a placeholder again.
        WebViewRegistry.shared.stop(recorded)
        let again = all(try reader.read(key: window, windows: [window]))
        XCTAssertEqual(again.filter { $0.type == .web }.count, 0)
        XCTAssertEqual(again.filter { $0.type == .placeholder }.map(\.label), ["web", "web", "blocked"])
        XCTAssertEqual(reader.webViews, [ObjectIdentifier(blocked): true])
    }

    func testAWebViewInABlockedSwiftUIViewIsFoundAsBlocked() throws {
        var made: [WKWebView] = []
        let options = options()
        let host = UIHostingController(rootView: VStack {
            Text("ready")
            RecordedWebView(options: options, onCreated: { made.append($0) }).frame(width: 200, height: 100)
            VStack {
                Text("covered")
                RecordedWebView(options: options, onCreated: { made.append($0) }).frame(width: 200, height: 100)
            }
            .rrBlock()
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        let reader = TreeReader(options: RecordOptions(), ids: IDStore(), pictures: Pictures())
        func all(_ node: Node) -> [Node] { [node] + node.children.flatMap(all) }
        var nodes: [Node] = []
        for _ in 0..<40 {
            pause(0.05)
            nodes = all(try reader.read(key: window, windows: [window]))
            if nodes.contains(where: { $0.text == "ready" }) { break }
        }
        webViews += made
        try XCTSkipUnless(nodes.contains { $0.text == "ready" }, "SwiftUI draws nothing in a test with no app around it")
        XCTAssertEqual(made.count, 2)
        XCTAssertEqual(nodes.filter { $0.type == .web }.count, 1)
        XCTAssertFalse(nodes.contains { $0.text == "covered" })
        XCTAssertEqual(reader.webViews.values.sorted { !$0 && $1 }, [false, true])
    }

    // MARK: Privacy in a page

    func testThePageMasksByTheRecordingsRules() {
        record {
            $0.maskAllInputs = false
            $0.maskInputOptions = [.email: true]
            $0.maskTextKeywords = ["card"]
            $0.maskTextPatterns = [try! NSRegularExpression(pattern: "(?i)^de\\d\\d")]
            $0.blockSelector = ["secret", .regex(try! NSRegularExpression(pattern: "^ad-"))]
            $0.ignoreSelector = ["name"]
            $0.sampling.scroll = 150
            $0.sampling.input = .last
            $0.checkoutEveryNms = 60_000
        }
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        func text(_ value: String, _ id: String) -> String {
            evaluate(webView, "return window.__rrm.maskTextFn('\(value)', document.getElementById('\(id)'))")
        }
        func input(_ value: String, _ id: String) -> String {
            evaluate(webView, "return window.__rrm.maskInputFn('\(value)', document.getElementById('\(id)'))")
        }
        XCTAssertEqual(text("4111 1111", "card-number"), "**** ****", "a keyword in the identifier")
        XCTAssertEqual(text("Hello there", "plain"), "Hello there")
        XCTAssertEqual(text("In a mask", "inside"), "** * ****", "the class rr-mask around it")
        XCTAssertEqual(text("DE00 1234", "plain"), "**** ****", "a pattern")
        XCTAssertEqual(text("DE00 1234", "iban"), "DE00 1234", "the class rrm-unmask")
        XCTAssertEqual(input("Ada", "name"), "Ada")
        XCTAssertEqual(input("a@example.com", "mail"), "*************")
        XCTAssertEqual(input("1234", "pin"), "****", "a password is masked whatever the options say")
        XCTAssertEqual(input("x", "shown"), "x")
        // rrweb takes selectors: an identifier is the test id, else the id. A regular expression marks what it matches.
        XCTAssertEqual(
            evaluate(webView, "return Array.from(document.querySelectorAll(window.__rrm.blockSelector)).map(function (e) { return e.id; }).join(',')"),
            "ad-top,other"
        )
        XCTAssertEqual(
            evaluate(webView, "return Array.from(document.querySelectorAll(window.__rrm.ignoreSelector)).map(function (e) { return e.id; }).join(',')"),
            "name"
        )
        XCTAssertEqual(
            evaluate(webView, """
            var o = window.__rrm;
            return [o.maskTextSelector, o.sampling.scroll, o.sampling.input, o.sampling.mousemove, o.sampling.mouseInteraction, o.checkoutEveryNms,
                    o.checkoutEveryNth, o.recordCrossOriginIframes, o.recordCanvas, o.inlineImages, o.collectFonts, o.maskInputOptions.password].join(' ')
            """),
            "* 150 last false false 60000  true false false false true"
        )
    }

    func testARegularExpressionJavaScriptCannotReadMasksEverything() {
        record { $0.maskTextPatterns = [try! NSRegularExpression(pattern: "\\Qcard\\E")] }
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 && !errors.all.isEmpty }, "errors: \(errors.all)")
        XCTAssertEqual(evaluate(webView, "return window.__rrm.maskTextFn('Hello there', document.getElementById('plain'))"), "***** *****")
        XCTAssertEqual(evaluate(webView, "return window.__rrm.maskInputFn('x', document.getElementById('shown'))"), "*")
        XCTAssertEqual(errors.all.count, 1)
        XCTAssertTrue(errors.all[0].contains("the page masks every text and every input value"), errors.all[0])
    }

    func testDataAndBlobAddressesAreTakenOutInThePage() throws {
        record { $0.transformImageUrlFn = { url, _ in url.components(separatedBy: "?")[0] } }
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        let snapshot = try XCTUnwrap(web.last).json()
        XCTAssertFalse(snapshot.contains("AAAA"), snapshot)
        XCTAssertFalse(snapshot.contains("BBBB"), snapshot)
        XCTAssertFalse(snapshot.contains("blob:"), snapshot)
        XCTAssertFalse(snapshot.contains("data:"), snapshot)
        XCTAssertTrue(snapshot.contains(#""src":"https://shop.example.com/a.png""#), "the app's function is called for an image address: \(snapshot)")
        XCTAssertTrue(snapshot.contains(#"background: url() no-repeat"#), snapshot)
    }

    func testDataAddressesAreKeptWhenTheAppAsksForThem() throws {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options(keepDataUrls: true))
        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        let snapshot = try XCTUnwrap(web.last).json()
        XCTAssertTrue(snapshot.contains("AAAA"), snapshot)
        XCTAssertTrue(snapshot.contains("BBBB"), snapshot)
        XCTAssertTrue(snapshot.contains("data:text/plain,hello"), snapshot)
        XCTAssertFalse(snapshot.contains("blob:"), snapshot)
    }

    // MARK: The call

    func testACallThatCannotBeFollowedIsReportedToTheNextRecording() {
        let webView = webView()
        let script = script()
        XCTAssertEqual(RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: [])).token, 0)
        RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: ["*"]))
        RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: ["https://shop.example.com"], scriptUrl: script.url))
        RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: ["https://shop.example.com"], scriptIntegrity: script.integrity)).stop()
        XCTAssertFalse(WebViewRegistry.shared.isRecorded(webView))
        XCTAssertEqual(webView.configuration.userContentController.userScripts.count, 0)
        record()
        XCTAssertTrue(wait { errors.all.count >= 4 })
        XCTAssertEqual(errors.all, [
            "rrmobile: web view: allowedOrigins must not be empty",
            "rrmobile: web view: allowedOrigins must not hold * alone; list the origins to record",
            "rrmobile: web view: scriptUrl and scriptIntegrity must be set together",
            "rrmobile: web view: scriptUrl and scriptIntegrity must be set together",
        ])
    }

    func testTheAppsOwnScriptsStayAndWebViewsCanShareAConfiguration() {
        let configuration = WKWebViewConfiguration()
        let own = WKUserScript(source: "window.__own = 1;", injectionTime: .atDocumentStart, forMainFrameOnly: true)
        let controller = configuration.userContentController
        controller.addUserScript(own)
        let first = webView(configuration)
        let second = webView(configuration)
        XCTAssertTrue(first.configuration.userContentController === second.configuration.userContentController)

        RRMobile.recordWebView(first, options: options())
        let later = WKUserScript(source: "window.__later = 1;", injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        controller.addUserScript(later)
        // A second web view on the same controller, a second call for the first, and other origins.
        let handle = RRMobile.recordWebView(second, options: options(["https://pay.example.com"]))
        RRMobile.recordWebView(first, options: options(["https://shop.example.com", "https://*.example.org"]))
        XCTAssertEqual(controller.userScripts.count, 3)
        XCTAssertEqual(controller.userScripts.filter { $0.source.hasPrefix("window.__") }.map(\.source), [own.source, later.source])

        // Each web view records the origins it lists, and no other.
        record()
        read()
        load(second)
        XCTAssertTrue(wait { evaluate(second, "return document.readyState") == "complete" })
        pause(0.3)
        XCTAssertEqual(evaluate(second, "return typeof window.__rrm + ' ' + window.__own + ' ' + window.__later"), "undefined 1 1")
        XCTAssertEqual(kinds, [])
        load(first)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")

        handle.stop()
        XCTAssertEqual(controller.userScripts.count, 3)
        WebViewRegistry.shared.stop(first)
        XCTAssertEqual(controller.userScripts.map(\.source), [own.source, later.source])
        // The names are free again, so the web view can be recorded anew.
        RRMobile.recordWebView(first, options: options())
        XCTAssertEqual(controller.userScripts.count, 3)
    }

    /// specs/platforms/ios.md, "Web views", rule 8: an app that takes all scripts off, as
    /// react-native-webview does, gets the SDK's back the next time the SDK looks, and the next page is recorded.
    func testTheScriptIsAddedAgainWhenTheAppTookAllScriptsOff() {
        record()
        let webView = webView()
        RRMobile.recordWebView(webView, options: options())
        let controller = webView.configuration.userContentController
        XCTAssertEqual(controller.userScripts.count, 1)

        controller.removeAllUserScripts()
        let own = WKUserScript(source: "window.__own = 1;", injectionTime: .atDocumentStart, forMainFrameOnly: true)
        controller.addUserScript(own)
        WebViewRegistry.shared.afterLook(session)
        XCTAssertEqual(controller.userScripts.count, 2)
        XCTAssertEqual(controller.userScripts.first?.source, own.source)

        // Looking again adds nothing more.
        WebViewRegistry.shared.afterLook(session)
        XCTAssertEqual(controller.userScripts.count, 2)

        read()
        load(webView)
        XCTAssertTrue(wait { kinds.count >= 2 }, "errors: \(errors.all)")
        XCTAssertEqual(evaluate(webView, "return String(window.__own)"), "1")
    }
}
