import SwiftUI
import WebKit

/// Options for `RRMobile.recordWebView`. The contract is in specs/api/web-views.md, and the rules in
/// specs/features/004-web-views.md.
public struct WebViewOptions: Sendable, Equatable {
    /// rrweb's record build of the release in specs/api/rrweb-parity.md, from rrweb's CDN.
    public static let defaultScriptUrl = "https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs"
    /// The integrity hash of `defaultScriptUrl`.
    public static let defaultScriptIntegrity = "sha384-LaXBXuovyBHuI5m56WHFJ6WM7rWhW8QhUqevk3cH0UWhfQTefP2Ce0opO7KoHoE9"

    /// The origins whose pages and frames are recorded, such as `https://shop.example.com`. A host
    /// that starts with `*.` matches its subdomains. Must not be empty, and must not hold `*` alone.
    public var allowedOrigins: [String]
    /// Where the page loads rrweb's record build. Nil for the default, `defaultScriptUrl`. Set
    /// together with `scriptIntegrity`.
    public var scriptUrl: String?
    /// The integrity hash of the script at `scriptUrl`, such as `sha384-…`. Nil for the default script's.
    public var scriptIntegrity: String?
    /// Keep `data:` URLs in the page's events. They can hold image data that the page carries.
    public var keepDataUrls: Bool

    public init(allowedOrigins: [String], scriptUrl: String? = nil, scriptIntegrity: String? = nil, keepDataUrls: Bool = false) {
        self.allowedOrigins = allowedOrigins
        self.scriptUrl = scriptUrl
        self.scriptIntegrity = scriptIntegrity
        self.keepDataUrls = keepDataUrls
    }
}

/// Returned by `RRMobile.recordWebView`. `stop` ends the recording of that web view's pages. Calling it
/// a second time does nothing.
public struct WebViewHandle: Sendable {
    let token: Int

    public func callAsFunction() { stop() }

    public func stop() {
        let token = token
        guard token != 0 else { return }
        if Thread.isMainThread {
            WebViewRegistry.shared.stop(token: token)
        } else {
            DispatchQueue.main.async { WebViewRegistry.shared.stop(token: token) }
        }
    }
}

public extension RRMobile {
    /// Records the pages of a web view (specs/api/web-views.md). Call it before the web view loads the
    /// page to record: a page that is already loaded is recorded from the next one. It works whether or
    /// not a recording is active, and a second call for the same web view replaces the first. It never
    /// throws: an error goes to the `errorHandler` of the active recording, or of the next one.
    @MainActor
    @discardableResult
    static func recordWebView(_ webView: WKWebView, options: WebViewOptions) -> WebViewHandle {
        WebViewRegistry.shared.record(webView, options: options)
    }
}

/// A `WKWebView` that records its own pages, as `RRMobile.recordWebView` does. It stops when it is
/// let go of. It is open, so an app can extend it. Create it before it loads the first page to record.
open class RRWebView: WKWebView {
    public init(frame: CGRect = .zero, configuration: WKWebViewConfiguration = WKWebViewConfiguration(), options: WebViewOptions) {
        super.init(frame: frame, configuration: configuration)
        RRMobile.recordWebView(self, options: options)
    }

    /// A web view that comes from a storyboard has no options, so its pages are not recorded. Pass it to
    /// `RRMobile.recordWebView` to record them.
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

/// Shows a `WKWebView` in SwiftUI and records its pages, as `RRMobile.recordWebView` does. `options`
/// are read when the web view is created. `factory` creates and sets up the web view, and `onCreated`
/// is called once right after its pages are recorded: load the first page there. `update` is called
/// each time SwiftUI updates the view. `onRelease` is called when SwiftUI lets go of the web view,
/// after the recording of its pages stopped.
public struct RecordedWebView: UIViewRepresentable {
    private let options: WebViewOptions
    private let factory: @MainActor () -> WKWebView
    private let onCreated: @MainActor (WKWebView) -> Void
    private let onRelease: @MainActor (WKWebView) -> Void
    private let update: @MainActor (WKWebView) -> Void

    public init(
        options: WebViewOptions,
        factory: @escaping @MainActor () -> WKWebView = { WKWebView(frame: .zero, configuration: WKWebViewConfiguration()) },
        onCreated: @escaping @MainActor (WKWebView) -> Void = { _ in },
        onRelease: @escaping @MainActor (WKWebView) -> Void = { _ in },
        update: @escaping @MainActor (WKWebView) -> Void = { _ in }
    ) {
        self.options = options
        self.factory = factory
        self.onCreated = onCreated
        self.onRelease = onRelease
        self.update = update
    }

    public final class Coordinator {
        let onRelease: @MainActor (WKWebView) -> Void

        init(onRelease: @escaping @MainActor (WKWebView) -> Void) {
            self.onRelease = onRelease
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onRelease: onRelease)
    }

    public func makeUIView(context: Context) -> WKWebView {
        let webView = factory()
        RRMobile.recordWebView(webView, options: options)
        onCreated(webView)
        return webView
    }

    public func updateUIView(_ webView: WKWebView, context: Context) {
        update(webView)
    }

    public static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        WebViewRegistry.shared.stop(webView)
        coordinator.onRelease(webView)
    }
}
