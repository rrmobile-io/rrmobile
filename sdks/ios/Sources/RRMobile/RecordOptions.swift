import Foundation

/// The kinds of input that `maskInputOptions` can name (specs/api/options.md#input-kinds).
public enum InputKind: String, Sendable, CaseIterable {
    case text, textarea, email, number, tel, url, search, select
}

/// Compares a view's identifier: a string matches an identifier equal to it, a regular
/// expression one it finds a match in (specs/api/privacy.md#selectors).
public enum IdentifierMatcher: @unchecked Sendable, ExpressibleByStringLiteral {
    case exact(String)
    case regex(NSRegularExpression)

    public init(stringLiteral value: String) { self = .exact(value) }

    func matches(_ identifier: String) -> Bool {
        switch self {
        case .exact(let value): return value == identifier
        case .regex(let expression):
            let range = NSRange(identifier.startIndex..., in: identifier)
            return expression.firstMatch(in: identifier, range: range) != nil
        }
    }
}

/// What `maskInputFn` and `maskTextFn` learn about the view a value belongs to. It gives no access to the view.
public struct ViewInfo: Sendable, Equatable {
    public enum Kind: String, Sendable { case input, text, image }
    public let kind: Kind
    /// For an input that is not a password input, its kind.
    public let inputKind: InputKind?
    public let isPassword: Bool
    /// The view's identifier, when it has one.
    public let identifier: String?
}

/// A caption or a timeline marker (specs/api/recorder.md#addannotation).
public enum Annotation: Sendable, Equatable {
    /// Shown during replay until the next caption. `nil` or an empty text clears the caption.
    case caption(String?)
    /// A marker on the replay's timeline. An empty text is ignored.
    case timelineMarker(String)
}

/// What the recorder reports to `errorHandler`.
public enum RRMobileError: Error, Sendable, Equatable, CustomStringConvertible {
    /// `record` was called on a thread that is not the main thread. Nothing was started.
    case notOnMainThread
    /// `record` was called while a recording was active. No second recording was started.
    case alreadyRecording
    /// An option had a value it cannot have, and its default was used.
    case invalidOption(String)
    /// The UI could not be read this time. The recorder tries again.
    case readFailed(String)
    /// This release of iOS keeps its UI in a form the SDK cannot read. The recording stopped.
    case unreadableSystem(String)

    public var description: String {
        switch self {
        case .notOnMainThread: return "rrmobile: record must be called on the main thread"
        case .alreadyRecording: return "rrmobile: a recording is already active"
        case .invalidOption(let text): return "rrmobile: invalid option: \(text)"
        case .readFailed(let text): return "rrmobile: the UI could not be read: \(text)"
        case .unreadableSystem(let text): return "rrmobile: this iOS release cannot be read: \(text)"
        }
    }
}

/// An interaction that `Sampling.touchInteractions` can turn off. The names are rrweb's.
public enum TouchInteraction: String, Sendable, Hashable, CaseIterable {
    case touchStart = "TouchStart"
    case touchEnd = "TouchEnd"
    case touchCancel = "TouchCancel"
    case focus = "Focus"
    case blur = "Blur"

    /// rrweb's number for the interaction.
    var number: Int {
        switch self {
        case .focus: return 5
        case .blur: return 6
        case .touchStart: return 7
        case .touchEnd: return 9
        case .touchCancel: return 10
        }
    }
}

/// Which changes to an input are recorded.
public enum InputSampling: Sendable {
    /// Every change.
    case all
    /// Only the value an input has when editing ends.
    case last
}

/// How often each kind of event is recorded (specs/api/options.md#sampling). Times are in milliseconds.
public struct Sampling: Sendable {
    /// Record at most one touch position per this many milliseconds. `nil` records no touch movement.
    public var touchMove: Int? = 50
    /// Collect touch positions for this long, then emit them as one event.
    public var touchMoveCallback = 500
    /// `false` records no touch interactions.
    public var touchInteraction = true
    /// Turns single interactions off.
    public var touchInteractions: [TouchInteraction: Bool] = [:]
    /// Record at most one scroll position per scrolling view per this many milliseconds.
    public var scroll = 100
    public var input = InputSampling.all
    /// Emit at most one UI change event per this many milliseconds. The UI is not read more often than this.
    public var mutation = 100

    public init() {}

    func allows(_ interaction: TouchInteraction) -> Bool {
        touchInteraction && touchInteractions[interaction] != false
    }
}

/// The options of `RRMobile.record` (specs/api/options.md). Every property has a default.
///
/// `plugins` and `transformImageUrlFn` come with the parts that use them.
public struct RecordOptions: @unchecked Sendable {
    /// Called when something inside the recorder fails.
    public var errorHandler: (@Sendable (any Error) -> Void)?

    /// Take a full snapshot after this many incremental events. Not set: none of this kind.
    public var checkoutEveryNth: Int?
    /// Take a full snapshot when this many milliseconds have passed since the last one. Not set: none of this kind.
    public var checkoutEveryNms: Int?
    public var sampling = Sampling()

    /// Mask the value of every input.
    public var maskAllInputs = true
    /// Which kinds of input are masked. Used only when `maskAllInputs` is false.
    public var maskInputOptions: [InputKind: Bool] = [:]
    /// Produces the masked value of an input. The default is one `*` per character.
    public var maskInputFn: (@Sendable (String, ViewInfo) -> String)?
    /// Produces the masked form of text outside inputs. The default is `*` for every character that is not white space.
    public var maskTextFn: (@Sendable (String, ViewInfo) -> String)?
    /// Mask a text when one of the words of its view's identifier is in this list.
    public var maskTextKeywords: [String] = RecordOptions.builtInKeywords
    /// Mask a text when the text itself matches one of these expressions.
    public var maskTextPatterns: [NSRegularExpression] = RecordOptions.builtInPatterns

    /// Block every view whose identifier matches.
    public var blockSelector: [IdentifierMatcher] = []
    /// Ignore every input whose identifier matches, and every input in a view whose identifier matches.
    public var ignoreSelector: [IdentifierMatcher] = []
    /// Mask every view whose identifier matches.
    public var maskTextSelector: [IdentifierMatcher] = []

    /// Put the device model in every meta event. The user's language is there with and without it.
    public var includePii = false

    /// iOS's own. A picture that is drawn in one color and is no larger than this many points on either
    /// side is recorded with its pixels, as most icons are (specs/features/005-small-one-color-pictures.md).
    /// `0` records no picture with its pixels.
    public var inlineIconSize = 24

    /// iOS's own. The queue `emit` is called on. The default is the SDK's own queue.
    public var emitQueue: DispatchQueue?

    public init() {}

    public static let builtInKeywords = [
        "password", "passwd", "pwd", "passcode", "pin", "secret", "token", "otp", "cvv", "cvc", "card", "iban",
        "ssn", "email", "phone", "address", "birth", "dob", "account", "balance",
    ]

    public static let builtInPatterns: [NSRegularExpression] = [
        #"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+"#,
        #"\b\d(?:[ -]?\d){12,18}\b"#,
        #"\+?\(?\d(?:[ ()-]{0,2}\d){6,14}(?!\d)"#,
    ].compactMap { try? NSRegularExpression(pattern: $0) }
}

/// Stops the recording it came from. Calling it a second time does nothing.
public struct StopHandle: Sendable {
    let token: Int

    public func callAsFunction() { stop() }

    public func stop() {
        Recorder.shared.stop(token: token)
    }
}
