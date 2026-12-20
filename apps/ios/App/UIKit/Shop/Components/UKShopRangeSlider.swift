import UIKit

/// A slider with two thumbs, for a range such as a lowest and a highest price. `UISlider` has one
/// thumb only, so this one is hand-made, as the SwiftUI shop's (catalog row SEL-10).
///
/// It is laid out from the left and mirrored as a whole in a right-to-left layout, so the lowest
/// value is on the leading side in both. VoiceOver reads each thumb as an adjustable element.
final class UKShopRangeSlider: UIControl {
    private(set) var range: ClosedRange<Double>
    /// The lowest and highest values the thumbs can reach.
    let limits: ClosedRange<Double>
    let step: Double
    /// Reads a value aloud, such as "$120".
    var valueLabel: (Double) -> String = { String(Int($0)) }

    private let thumb: CGFloat = 28
    private let track = UIView()
    private let fill = UIView()
    private let low = UIView()
    private let high = UIView()
    private var dragging: UIView?
    private lazy var lowElement = UKShopRangeThumbElement(slider: self, isLow: true)
    private lazy var highElement = UKShopRangeThumbElement(slider: self, isLow: false)

    init(range: ClosedRange<Double>, limits: ClosedRange<Double>, step: Double) {
        self.range = range
        self.limits = limits
        self.step = step
        super.init(frame: .zero)
        track.backgroundColor = UKTheme.outlineVariant
        track.layer.cornerRadius = 2
        fill.backgroundColor = UKTheme.primary
        fill.layer.cornerRadius = 2
        for view in [track, fill, low, high] {
            view.isUserInteractionEnabled = false
            addSubview(view)
        }
        for thumbView in [low, high] {
            thumbView.backgroundColor = UKTheme.background
            thumbView.layer.cornerRadius = thumb / 2
            thumbView.layer.borderWidth = 2
            thumbView.layer.shadowOffset = CGSize(width: 0, height: 1)
            thumbView.layer.shadowRadius = 2
            thumbView.layer.shadowOpacity = 0.15
        }
        UKShopStyle.onThemeChange(of: self) { view in
            guard let slider = view as? UKShopRangeSlider else { return }
            for thumbView in [slider.low, slider.high] {
                thumbView.layer.borderColor = UKTheme.primary.resolvedColor(with: slider.traitCollection).cgColor
            }
        }
        heightAnchor.constraint(equalToConstant: 44).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func setRange(_ newRange: ClosedRange<Double>) {
        range = newRange
        setNeedsLayout()
    }

    private var rightToLeft: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private var trackWidth: CGFloat { max(bounds.width - thumb, 1) }

    /// The x of a thumb's leading edge for a value, measured from the left in a left-to-right layout.
    private func position(_ value: Double) -> CGFloat {
        let span = limits.upperBound - limits.lowerBound
        guard span > 0 else { return 0 }
        return CGFloat((value - limits.lowerBound) / span) * trackWidth
    }

    /// Turns a position into an x on the screen, mirrored in a right-to-left layout.
    private func screenX(_ x: CGFloat, width: CGFloat = 0) -> CGFloat {
        rightToLeft ? bounds.width - x - width : x
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let middle = bounds.midY
        let lowX = position(range.lowerBound)
        let highX = position(range.upperBound)
        track.frame = CGRect(x: thumb / 2, y: middle - 2, width: trackWidth, height: 4)
        fill.frame = CGRect(x: screenX(lowX + thumb / 2, width: max(highX - lowX, 0)), y: middle - 2, width: max(highX - lowX, 0), height: 4)
        low.frame = CGRect(x: screenX(lowX, width: thumb), y: middle - thumb / 2, width: thumb, height: thumb)
        high.frame = CGRect(x: screenX(highX, width: thumb), y: middle - thumb / 2, width: thumb, height: thumb)
        lowElement.accessibilityFrameInContainerSpace = low.frame.insetBy(dx: -8, dy: -8)
        highElement.accessibilityFrameInContainerSpace = high.frame.insetBy(dx: -8, dy: -8)
    }

    // MARK: Touches

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let x = touch.location(in: self).x
        let lowDistance = abs(low.frame.midX - x)
        let highDistance = abs(high.frame.midX - x)
        // When the thumbs meet, the one that can still move toward the touch takes it.
        if lowDistance == highDistance {
            let towardLow = rightToLeft ? x > low.frame.midX : x < low.frame.midX
            dragging = towardLow ? low : high
        } else {
            dragging = lowDistance < highDistance ? low : high
        }
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let x = touch.location(in: self).x
        let fromLeft = rightToLeft ? bounds.width - x : x
        let fraction = Double((fromLeft - thumb / 2) / trackWidth)
        let raw = limits.lowerBound + min(max(fraction, 0), 1) * (limits.upperBound - limits.lowerBound)
        let value = (raw / step).rounded() * step
        if dragging === low {
            set(min(value, range.upperBound)...range.upperBound)
        } else {
            set(range.lowerBound...max(value, range.lowerBound))
        }
        return true
    }

    override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        dragging = nil
    }

    fileprivate func set(_ newRange: ClosedRange<Double>) {
        guard newRange != range else { return }
        range = newRange
        setNeedsLayout()
        sendActions(for: .valueChanged)
    }

    // MARK: VoiceOver

    override var accessibilityElements: [Any]? {
        get { [lowElement, highElement] }
        set {}
    }

    fileprivate func adjust(low isLow: Bool, by delta: Double) {
        if isLow {
            let next = min(max(range.lowerBound + delta, limits.lowerBound), range.upperBound)
            set(next...range.upperBound)
        } else {
            let next = max(min(range.upperBound + delta, limits.upperBound), range.lowerBound)
            set(range.lowerBound...next)
        }
    }
}

/// One thumb of `UKShopRangeSlider` for VoiceOver: "Lowest" or "Highest", adjustable.
private final class UKShopRangeThumbElement: UIAccessibilityElement {
    private weak var slider: UKShopRangeSlider?
    private let isLow: Bool

    init(slider: UKShopRangeSlider, isLow: Bool) {
        self.slider = slider
        self.isLow = isLow
        super.init(accessibilityContainer: slider)
        accessibilityLabel = isLow ? "Lowest" : "Highest"
        accessibilityTraits = .adjustable
    }

    override var accessibilityValue: String? {
        get {
            guard let slider else { return nil }
            return slider.valueLabel(isLow ? slider.range.lowerBound : slider.range.upperBound)
        }
        set {}
    }

    override func accessibilityIncrement() {
        slider?.adjust(low: isLow, by: slider?.step ?? 1)
    }

    override func accessibilityDecrement() {
        slider?.adjust(low: isLow, by: -(slider?.step ?? 1))
    }
}
