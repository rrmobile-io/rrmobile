import SwiftUI
import UIKit

/// The privacy markers and the identifier, as SwiftUI modifiers (specs/platforms/ios.md#markers).
public extension View {
    /// Blocks this view: nothing of it or of anything inside it is recorded. A placeholder of the same
    /// size takes its place.
    func rrBlock() -> some View { modifier(MarkerModifier(kind: .block)) }

    /// Ignores the inputs in this view: they are recorded, but changes to their values are not.
    func rrIgnore() -> some View { modifier(MarkerModifier(kind: .ignore)) }

    /// Masks every text and every input value in this view.
    func rrMask() -> some View { modifier(MarkerModifier(kind: .mask)) }

    /// Records every text and every input value in this view as it is. A password input is unmasked
    /// only when the marker is on the input itself.
    func rrUnmask() -> some View { modifier(MarkerModifier(kind: .unmask)) }

    /// Gives this view the identifier that selectors and keywords are matched against. It is also set
    /// as the view's accessibility identifier, so one call serves UI tests and recordings.
    func rrIdentifier(_ identifier: String) -> some View {
        accessibilityIdentifier(identifier).modifier(MarkerModifier(kind: .identifier(identifier)))
    }

    /// Tells the recorder the address this view's picture was loaded from, so that the picture is
    /// recorded by its URL. It works with any image library. `nil` marks nothing.
    func rrImageUrl(_ url: URL?) -> some View { modifier(MarkerModifier(kind: .imageUrl(url?.absoluteString ?? ""))) }

    /// Tells the recorder the address this view's picture was loaded from. `nil` marks nothing.
    func rrImageUrl(_ url: String?) -> some View { modifier(MarkerModifier(kind: .imageUrl(url ?? ""))) }
}

enum MarkerKind: Hashable {
    case block, ignore, mask, unmask
    case identifier(String)
    case imageUrl(String)
}

/// What the two views of one marker share, so that the reader knows which end belongs to which start.
final class MarkerPair {}

/// Puts an empty view behind the marked view and one in front of it. SwiftUI's display list keeps
/// draw order, so what it lists between the two is the marked view and everything inside it.
struct MarkerModifier: ViewModifier {
    let kind: MarkerKind
    @State private var pair = MarkerPair()

    func body(content: Content) -> some View {
        content
            .background(MarkerEdge(kind: kind, isStart: true, pair: pair).allowsHitTesting(false).accessibilityHidden(true))
            .overlay(MarkerEdge(kind: kind, isStart: false, pair: pair).allowsHitTesting(false).accessibilityHidden(true))
    }
}

struct MarkerEdge: UIViewRepresentable {
    let kind: MarkerKind
    let isStart: Bool
    let pair: MarkerPair

    func makeUIView(context: Context) -> MarkerView {
        let view = MarkerView()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.isOpaque = false
        view.backgroundColor = nil
        return view
    }

    func updateUIView(_ view: MarkerView, context: Context) {
        view.kind = kind
        view.isStart = isStart
        view.pair = pair
    }
}

/// One of a marker's two views. It draws nothing and takes no touch.
final class MarkerView: UIView {
    var kind = MarkerKind.mask
    var isStart = true
    var pair: MarkerPair?

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }
}
