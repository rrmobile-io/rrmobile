import SwiftUI

/// A slider with two thumbs, for a range such as a lowest and a highest price.
/// SwiftUI has a slider with one thumb only, so this one is hand-made (catalog row SEL-10).
struct RangeSlider: View {
    @Binding var range: ClosedRange<Double>
    let bounds: ClosedRange<Double>
    var step: Double = 1
    /// Reads a value aloud, such as "$120".
    var valueLabel: (Double) -> String = { String(Int($0)) }

    private let thumb: CGFloat = 28

    var body: some View {
        GeometryReader { geometry in
            let track = max(geometry.size.width - thumb, 1)
            let low = position(range.lowerBound, track: track)
            let high = position(range.upperBound, track: track)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.outlineVariant)
                    .frame(height: 4)
                    .padding(.horizontal, thumb / 2)
                Capsule()
                    .fill(Theme.primary)
                    .frame(width: max(high - low, 0), height: 4)
                    .offset(x: low + thumb / 2)
                thumbView
                    .offset(x: low)
                    .gesture(drag(track: track) { value in
                        range = min(value, range.upperBound)...range.upperBound
                    })
                    .accessibilityLabel("Lowest")
                    .accessibilityValue(valueLabel(range.lowerBound))
                    .accessibilityAdjustableAction { direction in
                        let next = range.lowerBound + (direction == .increment ? step : -step)
                        range = min(max(next, bounds.lowerBound), range.upperBound)...range.upperBound
                    }
                thumbView
                    .offset(x: high)
                    .gesture(drag(track: track) { value in
                        range = range.lowerBound...max(value, range.lowerBound)
                    })
                    .accessibilityLabel("Highest")
                    .accessibilityValue(valueLabel(range.upperBound))
                    .accessibilityAdjustableAction { direction in
                        let next = range.upperBound + (direction == .increment ? step : -step)
                        range = range.lowerBound...max(min(next, bounds.upperBound), range.lowerBound)
                    }
            }
            .frame(height: geometry.size.height)
            .coordinateSpace(.named("range-slider"))
        }
        .frame(height: 44)
        // Laid out left to right, then mirrored as a whole for a right-to-left layout,
        // so offsets and drag positions mean the same thing in both.
        .environment(\.layoutDirection, .leftToRight)
        .flipsForRightToLeftLayoutDirection(true)
    }

    private var thumbView: some View {
        Circle()
            .fill(Theme.background)
            .overlay { Circle().strokeBorder(Theme.primary, lineWidth: 2) }
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
            .frame(width: thumb, height: thumb)
            .frame(height: 44)
            .contentShape(Rectangle())
    }

    private func position(_ value: Double, track: CGFloat) -> CGFloat {
        let span = bounds.upperBound - bounds.lowerBound
        guard span > 0 else { return 0 }
        return CGFloat((value - bounds.lowerBound) / span) * track
    }

    /// A drag along the track, as a value snapped to the step.
    private func drag(track: CGFloat, set: @escaping (Double) -> Void) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("range-slider"))
            .onChanged { gesture in
                let fraction = Double((gesture.location.x - thumb / 2) / track)
                let raw = bounds.lowerBound + min(max(fraction, 0), 1) * (bounds.upperBound - bounds.lowerBound)
                set((raw / step).rounded() * step)
            }
    }
}
