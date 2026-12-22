import Foundation
@_spi(ReactNative) import RRMobileRecorder
import UIKit
import WebKit

/// Between the Turbo Module, `RRMobileRNRecorderModule.mm`, and the iOS SDK's Swift API
/// (decision 0032, point 3). The module runs every call on the main thread, in the order JavaScript
/// made it (specs/platforms/react-native.md, "Recording", rule 2), and hands it on here.
///
/// Events leave through `onEvent` on the SDK's queue, one at a time and in order; errors through
/// `onError`, on whichever thread the SDK reports them. Both reach JavaScript through the module's
/// event emitters, which are safe from any thread and keep the order of one thread.
@objc(RRMobileRNRecorderBridge)
@MainActor
public final class RRMobileRNRecorderBridge: NSObject {
    /// The JavaScript recording's number, the event as JSON, and whether it is part of a checkout.
    public typealias EventSink = @Sendable (_ recording: Int, _ json: String, _ isCheckout: Bool) -> Void
    /// The JavaScript recording's number and the error's message.
    public typealias ErrorSink = @Sendable (_ recording: Int, _ message: String) -> Void

    private let onEvent: EventSink
    private let onError: ErrorSink
    /// What stops each recording this bridge started, by its JavaScript number.
    private var stops: [Int: StopHandle] = [:]
    /// The recording started last, which a payload that cannot be read is reported to.
    private var latest: Int?
    /// The web views of `RRWebView` whose pages are recorded, by the number JavaScript has.
    private var webViews: [Int: WebViewHandle] = [:]
    private var nextWebView = 1

    @objc(initWithOnEvent:onError:)
    public init(onEvent: @escaping EventSink, onError: @escaping ErrorSink) {
        self.onEvent = onEvent
        self.onError = onError
        super.init()
    }

    /// Starts the recording `recording` with the options JSON of `src/options.ts`.
    @objc
    public func record(_ recording: Int, options json: String, sendsEvents: Bool) {
        let onError = onError
        var options = RRMobileRNOptions.recordOptions(json: json, recording: recording) { message in
            onError(recording, message)
        }
        options.errorHandler = { error in onError(recording, Self.message(of: error)) }
        let onEvent = onEvent
        // Without emit, as for a recording only the uploader sends, no event crosses (rule 5).
        let emit: @Sendable (Event, Bool) -> Void
        if sendsEvents {
            emit = { event, isCheckout in onEvent(recording, event.json(), isCheckout) }
        } else {
            emit = { _, _ in }
        }
        stops[recording] = RRMobile.record(options, emit: emit)
        latest = recording
    }

    /// Stops the recording `recording`. Another recording, as one the uploader started, goes on.
    @objc
    public func stop(_ recording: Int) {
        stops.removeValue(forKey: recording)?.stop()
        RRMobileRNPlugins.shared.forget(recording: recording)
        if latest == recording { latest = nil }
    }

    /// Stops every recording this bridge started, when React Native tears its module down, as on a
    /// reload of the JavaScript.
    @objc
    public func stopAll() {
        for recording in Array(stops.keys) { stop(recording) }
        for handle in webViews.values { handle.stop() }
        webViews.removeAll()
    }

    /// Records the pages of the `WKWebView` inside the view `find` returns
    /// (specs/platforms/react-native.md, "Web views", rule 3). JavaScript names the view as soon as
    /// it is mounted, and react-native-webview makes its `WKWebView` once its view is in a window, so
    /// this looks again on each frame for a while. `resolve` gets a number for `stopWebView`, or 0
    /// when the options cannot be read or no web view came in time: `RRWebView` loads its page all
    /// the same.
    @objc(recordWebViewIn:options:resolve:)
    public func recordWebView(in find: @escaping () -> UIView?, options json: String, resolve: @escaping (Int) -> Void) {
        guard let options = RRMobileRNOptions.webViewOptions(json: json) else {
            report("rrmobile: the options of RRWebView could not be read, so its pages are not recorded.")
            resolve(0)
            return
        }
        let until = Date().addingTimeInterval(2)
        func look() {
            if let webView = Self.webView(in: find()) {
                let number = nextWebView
                nextWebView += 1
                webViews[number] = RRMobile.recordWebView(webView, options: options)
                resolve(number)
            } else if Date() >= until {
                report("rrmobile: RRWebView found no web view to record, so its pages are not recorded.")
                resolve(0)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.016) { MainActor.assumeIsolated { look() } }
            }
        }
        look()
    }

    @objc
    public func stopWebView(_ handle: Int) {
        webViews.removeValue(forKey: handle)?.stop()
    }

    /// The first `WKWebView` in `view` or under it, breadth first.
    private static func webView(in view: UIView?) -> WKWebView? {
        var queue = view.map { [$0] } ?? []
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if let webView = next as? WKWebView { return webView }
            queue.append(contentsOf: next.subviews)
        }
        return nil
    }

    /// An error of a call made outside a recording's own, for the recording started last.
    private func report(_ message: String) {
        if let latest { onError(latest, message) }
    }

    @objc
    public func setScreenName(_ name: String) {
        RRMobile.setScreenName(name)
    }

    /// `payload` is JSON.
    @objc
    public func addCustomEvent(_ tag: String, payload: String) {
        guard let value = payloadValue(payload) else { return }
        RRMobile.addCustomEvent(tag, payload: value)
    }

    /// `kind` is `caption` or `timelineMarker`.
    @objc
    public func addAnnotation(_ kind: String, text: String?) {
        guard let annotation = Self.annotation(kind, text: text) else { return }
        RRMobile.addAnnotation(annotation)
    }

    @objc
    public func takeFullSnapshot(_ isCheckout: Bool) {
        RRMobile.takeFullSnapshot(isCheckout: isCheckout)
    }

    /// A payload of plugin `plugin` of the recording `recording`, as JSON.
    @objc
    public func addPluginEvent(_ recording: Int, plugin: Int, payload: String) {
        guard let value = RRMobileRNOptions.jsonValue(json: payload) else {
            onError(recording, "rrmobile: a plugin's payload could not be read, so no event is added.")
            return
        }
        RRMobileRNPlugins.shared.add(recording: recording, index: plugin, payload: value)
    }

    /// Sets the marker of `RRMobileMarkerView` on its view: rrweb's class name in the SDK's `rrClass`
    /// (specs/platforms/react-native.md, "Markers", rule 2). `nil` or an empty text takes it off.
    @objc(setMarker:onView:)
    public static func setMarker(_ marker: String?, on view: UIView) {
        view.rrClass = (marker?.isEmpty ?? true) ? nil : marker
    }

    /// Notes the address of the source of the image view inside React Native's `RCTImageComponentView`,
    /// when it is an http or https address, so that the picture is recorded by its URL (feature spec
    /// 010, rule 19). Any other address, such as a file of the app's own, or `nil`, takes it off.
    @objc(setImageUrl:onImageView:)
    public static func setImageUrl(_ url: String?, on view: UIImageView) {
        objc_setAssociatedObject(view, sourceUrlKey, networkAddress(url), .OBJC_ASSOCIATION_COPY_NONATOMIC)
        markImage(view)
    }

    /// Notes the address `<RRImageUrl>` gives an image view inside it, when it is an http or https
    /// address (specs/platforms/react-native.md, "Image URLs", rule 4). `nil` takes it off.
    @objc(setMarkerImageUrl:onImageView:)
    public static func setMarkerImageUrl(_ url: String?, on view: UIImageView) {
        objc_setAssociatedObject(view, markerUrlKey, networkAddress(url), .OBJC_ASSOCIATION_COPY_NONATOMIC)
        markImage(view)
    }

    /// Gives `view` the iOS SDK's image URL marker: the address of `<RRImageUrl>` when there is one,
    /// and the address of React Native's own source otherwise.
    private static func markImage(_ view: UIImageView) {
        let marker = objc_getAssociatedObject(view, markerUrlKey) as? String
        view.rrImageUrl(marker ?? objc_getAssociatedObject(view, sourceUrlKey) as? String)
    }

    private nonisolated(unsafe) static let sourceUrlKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
    private nonisolated(unsafe) static let markerUrlKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))

    /// Tells the iOS SDK what a React Native view draws in place of its layer's background, border and
    /// corners: React Native draws a border that is not plain, a border with rounded corners and an
    /// outline as pictures, which the SDK cannot read (feature spec 010, rule 20). `radii` are the top
    /// left, top right, bottom right and bottom left corners; `borderWidths` and `borderColors` the top,
    /// right, bottom and left sides, with `NSNull` for a side with no color. A width of 0 is no border
    /// or no outline.
    /// Each of `shadows` is one box shadow, the one drawn over the others first: its color or `NSNull`,
    /// how far right and down it is moved, its blur, its spread, and whether it is drawn inside the box.
    /// `gradient` is the one gradient that fills the box, or nil.
    @objc(setDrawnBoxOn:background:borderWidths:borderColors:radii:outlineWidth:outlineColor:outlineOffset:shadows:gradient:)
    public static func setDrawnBox(
        on view: UIView,
        background: UIColor?,
        borderWidths: [NSNumber],
        borderColors: [Any],
        radii: [NSNumber],
        outlineWidth: CGFloat,
        outlineColor: UIColor?,
        outlineOffset: CGFloat,
        shadows: [[Any]],
        gradient: CAGradientLayer?
    ) {
        let number = { (value: Any) in CGFloat((value as? NSNumber)?.doubleValue ?? 0) }
        let drawn = shadows.compactMap { shadow -> DrawnShadow? in
            guard shadow.count == 6 else { return nil }
            return DrawnShadow(
                color: shadow[0] as? UIColor, offsetX: number(shadow[1]), offsetY: number(shadow[2]), blur: number(shadow[3]),
                spread: number(shadow[4]), inset: (shadow[5] as? NSNumber)?.boolValue ?? false
            )
        }
        view.rrDrawnBox(DrawnBox(
            backgroundColor: background,
            borderWidths: borderWidths.map { CGFloat($0.doubleValue) },
            borderColors: borderColors.map { $0 as? UIColor },
            cornerRadii: radii.map { CGFloat($0.doubleValue) },
            outlineWidth: outlineWidth,
            outlineColor: outlineColor,
            outlineOffset: outlineOffset,
            shadows: drawn,
            backgroundGradient: gradient
        ))
    }

    /// Takes the box off: the view draws only what its layer says.
    @objc(clearDrawnBoxOn:)
    public static func clearDrawnBox(on view: UIView) {
        view.rrDrawnBox(nil)
    }

    /// How a paragraph lays out its text, as React Native's props have it (feature spec 010, rule 9):
    /// the most lines, 0 for no limit, how a text that does not fit is cut, and whether it shrinks to
    /// fit, down to a font size or a scale. A size or scale that is no number was not set.
    @objc(setDrawnParagraphOn:lineLimit:truncation:shrinksToFit:minimumFontSize:minimumFontScale:)
    public static func setDrawnParagraph(
        on view: UIView,
        lineLimit: Int,
        truncation: NSLineBreakMode,
        shrinksToFit: Bool,
        minimumFontSize: CGFloat,
        minimumFontScale: CGFloat
    ) {
        view.rrDrawnParagraph(DrawnParagraph(
            lineLimit: max(0, lineLimit),
            truncation: truncation,
            shrinksToFit: shrinksToFit,
            minimumFontSize: minimumFontSize.isFinite && minimumFontSize > 0 ? minimumFontSize : nil,
            minimumFontScale: minimumFontScale.isFinite && minimumFontScale > 0 ? minimumFontScale : nil
        ))
    }

    /// Takes it off: the paragraph is laid out as the iOS SDK does with nothing told.
    @objc(clearDrawnParagraphOn:)
    public static func clearDrawnParagraph(on view: UIView) {
        view.rrDrawnParagraph(nil)
    }

    /// `text` when it is an http or https address with a host, otherwise `nil`.
    nonisolated static func networkAddress(_ text: String?) -> String? {
        guard let text, let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = parts.host, !host.isEmpty else { return nil }
        return text
    }

    private func payloadValue(_ json: String) -> JSONValue? {
        if let value = RRMobileRNOptions.jsonValue(json: json) { return value }
        if let latest { onError(latest, "rrmobile: a payload could not be read, so no event is added.") }
        return nil
    }

    /// The annotation of `addAnnotation(kind, text)`, the same for the uploader.
    public nonisolated static func annotation(_ kind: String, text: String?) -> Annotation? {
        switch kind {
        case "caption": return .caption(text)
        case "timelineMarker": return .timelineMarker(text ?? "")
        default: return nil
        }
    }

    /// The message an error is reported to JavaScript with.
    public nonisolated static func message(of error: any Error) -> String {
        String(describing: error)
    }
}
