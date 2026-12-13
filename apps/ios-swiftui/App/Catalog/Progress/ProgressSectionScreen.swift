import SwiftUI

/// Catalog section PRG: the views that say how far something is, or that it is still going.
/// Rows PRG-01 and PRG-02 are shared with Android; PRG-51 to PRG-53 exist in SwiftUI only.
struct ProgressSectionScreen: View {
    var body: some View {
        SectionPage(title: "Progress and loading", code: "PRG") {
            LinearProgress()
            CircularProgress()
            Gauges()
            TimerProgress()
            CustomProgress()
        }
    }
}

// MARK: - PRG-01

private struct LinearProgress: View {
    @State private var value = 0.4

    var body: some View {
        Element(id: "PRG-01", title: "Linear ProgressView") {
            Caption("With a value")
            ProgressView(value: value)
                .accessibilityIdentifier("PRG-01-plain")
            Caption("With a label and a current-value label")
            ProgressView(value: value) {
                Text("Uploading the receipt")
            } currentValueLabel: {
                Text("\(Int((value * 100).rounded())) of 100")
            }
            .accessibilityIdentifier("PRG-01-labels")
            Caption("Tinted, out of a total of 8")
            ProgressView("Steps done", value: (value * 8).rounded(), total: 8)
                .tint(Theme.accent)
                .accessibilityIdentifier("PRG-01-tinted")
            Caption("With no value: a linear style has nothing to draw but the label")
            ProgressView("Waiting for the server")
                .progressViewStyle(.linear)
                .accessibilityIdentifier("PRG-01-indeterminate")
            HStack(spacing: 8) {
                Button("Less") { value = max(0, value - 0.2) }
                    .accessibilityIdentifier("PRG-01-less")
                Button("More") { value = min(1, value + 0.2) }
                    .accessibilityIdentifier("PRG-01-more")
                Button("Animated to full") {
                    withAnimation(.easeInOut(duration: 1.5)) { value = 1 }
                }
                .accessibilityIdentifier("PRG-01-animate")
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            Readout("value: \(value.formatted(.number.precision(.fractionLength(1))))")
        }
    }
}

// MARK: - PRG-02

private struct CircularProgress: View {
    private let sizes: [(String, ControlSize)] = [
        ("mini", .mini), ("small", .small), ("regular", .regular), ("large", .large), ("extraLarge", .extraLarge),
    ]

    @State private var loading = true

    var body: some View {
        Element(id: "PRG-02", title: "Circular ProgressView", note: "The spinner never stops by itself. It is on screen for as long as the switch is on.") {
            Toggle("Loading", isOn: $loading)
                .accessibilityIdentifier("PRG-02-toggle")
            if loading {
                Caption("The spinner in every controlSize")
                HStack(alignment: .bottom, spacing: 20) {
                    ForEach(sizes, id: \.0) { size in
                        VStack(spacing: 6) {
                            ProgressView()
                                .controlSize(size.1)
                            Text(size.0)
                                .appFont(.labelSmall)
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                    }
                }
                .accessibilityIdentifier("PRG-02-sizes")
                Caption("With a label, and tinted")
                HStack(spacing: 32) {
                    ProgressView("Loading the order")
                    ProgressView()
                        .controlSize(.large)
                        .tint(Theme.accent)
                }
                Caption("The circular style with a value")
                ProgressView(value: 0.65)
                    .progressViewStyle(.circular)
                    .accessibilityIdentifier("PRG-02-value")
            }
        }
    }
}

// MARK: - PRG-51

private struct Gauges: View {
    @State private var level = 62.0

    var body: some View {
        Element(id: "PRG-51", title: "Gauge") {
            Slider(value: $level, in: 0...100)
                .accessibilityIdentifier("PRG-51-slider")
            Caption("The default style, with all four labels")
            labelled
            Caption("linearCapacity")
            labelled.gaugeStyle(.linearCapacity)
            Caption("accessoryLinear and accessoryLinearCapacity")
            labelled.gaugeStyle(.accessoryLinear)
            labelled.gaugeStyle(.accessoryLinearCapacity)
            Caption("accessoryCircular and accessoryCircularCapacity; the last two have a gradient for a tint")
            HStack(spacing: 24) {
                labelled.gaugeStyle(.accessoryCircular)
                labelled.gaugeStyle(.accessoryCircularCapacity)
                labelled.gaugeStyle(.accessoryCircular)
                    .tint(Gradient(colors: [.green, .yellow, .red]))
                labelled.gaugeStyle(.accessoryCircularCapacity)
                    .tint(Gradient(colors: [.blue, .purple]))
            }
            .padding(.top, 4)
            Caption("accessoryLinear with a gradient")
            Gauge(value: level, in: 0...100) {
                Text("Stock")
            }
            .gaugeStyle(.accessoryLinear)
            .tint(Gradient(colors: [.green, .yellow, .red]))
            .accessibilityIdentifier("PRG-51-gradient")
        }
    }

    private var labelled: some View {
        Gauge(value: level, in: 0...100) {
            Text("Stock")
        } currentValueLabel: {
            Text(String(Int(level)))
        } minimumValueLabel: {
            Text("0")
        } maximumValueLabel: {
            Text("100")
        }
    }
}

// MARK: - PRG-52

private struct TimerProgress: View {
    private static let length: TimeInterval = 20

    @State private var start = Date.now

    var body: some View {
        Element(
            id: "PRG-52",
            title: "ProgressView(timerInterval:)",
            note: "The system moves the bar and the time by itself. The app draws nothing while it runs."
        ) {
            Caption("Counting down 20 seconds")
            ProgressView(timerInterval: interval, countsDown: true) {
                Text("The offer ends in")
            }
            .accessibilityIdentifier("PRG-52-down")
            Caption("Counting up, with its own current-value label")
            ProgressView(timerInterval: interval, countsDown: false) {
                Text("Packing your order")
            } currentValueLabel: {
                Text(timerInterval: interval, countsDown: false)
            }
            .tint(Theme.accent)
            .accessibilityIdentifier("PRG-52-up")
            Button("Start again") {
                start = .now
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            .accessibilityIdentifier("PRG-52-restart")
        }
    }

    private var interval: ClosedRange<Date> {
        start...start.addingTimeInterval(Self.length)
    }
}

// MARK: - PRG-53

private struct CustomProgress: View {
    @State private var value = 0.5

    var body: some View {
        Element(id: "PRG-53", title: "Custom ProgressViewStyle", note: "The app draws these itself from the fraction the ProgressView holds.") {
            Caption("A ring with the percentage inside")
            ProgressView(value: value)
                .progressViewStyle(RingProgressStyle())
                .frame(width: 88, height: 88)
                .accessibilityIdentifier("PRG-53-ring")
            Caption("Five steps")
            ProgressView(value: value) {
                Text("Checkout")
            }
            .progressViewStyle(StepsProgressStyle(steps: 5))
            .accessibilityIdentifier("PRG-53-steps")
            Caption("With no value, the same styles get nil for a fraction")
            ProgressView()
                .progressViewStyle(StepsProgressStyle(steps: 5))
            HStack(spacing: 8) {
                Button("Less") {
                    withAnimation { value = max(0, value - 0.2) }
                }
                .accessibilityIdentifier("PRG-53-less")
                Button("More") {
                    withAnimation { value = min(1, value + 0.2) }
                }
                .accessibilityIdentifier("PRG-53-more")
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
        }
    }
}

private struct RingProgressStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        let fraction = configuration.fractionCompleted ?? 0
        ZStack {
            Circle()
                .stroke(Theme.surfaceContainerHighest, lineWidth: 10)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((fraction * 100).rounded()))%")
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.onSurface)
                .contentTransition(.numericText())
        }
        .padding(5)
    }
}

private struct StepsProgressStyle: ProgressViewStyle {
    let steps: Int

    func makeBody(configuration: Configuration) -> some View {
        let done = configuration.fractionCompleted.map { Int(($0 * Double(steps)).rounded()) }
        VStack(alignment: .leading, spacing: 6) {
            configuration.label
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
            HStack(spacing: 4) {
                ForEach(0..<steps, id: \.self) { step in
                    Capsule()
                        .fill(fill(step: step, done: done))
                        .frame(height: 8)
                }
            }
            Text(done.map { "\($0) of \(steps) steps" } ?? "no value")
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(Theme.onSurfaceVariant)
        }
    }

    private func fill(step: Int, done: Int?) -> Color {
        guard let done else { return Theme.outline.opacity(0.4) }
        return step < done ? Theme.primary : Theme.surfaceContainerHighest
    }
}
