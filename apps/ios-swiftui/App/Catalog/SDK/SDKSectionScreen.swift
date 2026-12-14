import SwiftUI

/// Catalog section SDK: the controls of the SDK under test. Rows SDK-01 to SDK-07.
///
/// Every call goes to Recording.swift, the one file that talks to the SDK. The SDK has no markers
/// yet, so the rows SDK-02 and SDK-03 mark nothing.
struct SDKSectionScreen: View {
    var body: some View {
        SectionPage(title: "SDK controls", code: "SDK") {
            SessionControl()
            MarkerOnOneView()
            NestedMarkers()
            CustomEvents()
            LiveEventLog()
            ExportSession()
            Element(
                id: "SDK-07",
                title: "Stress test",
                note: "A screen where everything moves at once: animations, an endless progress bar and a list that scrolls "
                    + "by itself. With the SDK, it shows how many events and bytes the recorder emits each second."
            ) {
                DemoLink("Open the stress test", id: "SDK-07-stress")
            }
        }
    }
}

/// The state of the recording, in one line.
private struct NoSDKLine: View {
    var body: some View {
        Label(Recording.statusText, systemImage: "record.circle")
            .appFont(.bodySmall)
            .foregroundStyle(Theme.onSurfaceVariant)
    }
}

// MARK: - SDK-01

private struct SessionControl: View {
    var body: some View {
        Element(
            id: "SDK-01",
            title: "Start, pause, resume, stop",
            note: "Pause closes the recording for now, and Resume carries on under the same recording. "
                + "After Stop, the next Start begins a new recording. The settings panel has the same four buttons."
        ) {
            Label(Recording.statusText, systemImage: "record.circle")
                .appFont(.titleSmall)
                .foregroundStyle(Theme.onSurface)
                .accessibilityIdentifier("SDK-01-status")
            FlowLayout(spacing: 8) {
                Button("Start", action: Recording.start)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("SDK-01-start")
                Button("Pause", action: Recording.pause)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SDK-01-pause")
                Button("Resume", action: Recording.resume)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SDK-01-resume")
                Button("Stop", action: Recording.stop)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SDK-01-stop")
            }
            .disabled(!Recording.available)
            .padding(.top, 4)
            Caption("Recordings are sent to")
            Readout(Recording.serverURL)
                .accessibilityIdentifier("SDK-01-server")
            Caption("Recording ID")
            Readout(Recording.recordingID ?? "none yet")
                .accessibilityIdentifier("SDK-01-recording-id")
        }
    }
}

// MARK: - SDK-02

private struct MarkerOnOneView: View {
    @State private var marker = RecordingMarker.none
    @State private var note = "Leave it with the neighbor at number 12"

    var body: some View {
        Element(
            id: "SDK-02",
            title: "Mask this view, unmask this view",
            note: "A marker tells the recorder what to do with one view and everything in it: Mask hides its text and "
                + "what is typed, Unmask records both as they are."
        ) {
            Picker("Marker", selection: $marker) {
                ForEach([RecordingMarker.none, .mask, .unmask], id: \.self) { marker in
                    Text(marker.rawValue).tag(marker)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("SDK-02-marker")
            VStack(alignment: .leading, spacing: 8) {
                Text("Order 1042 is on its way.")
                    .appFont(.bodyLarge)
                    .foregroundStyle(Theme.onSurface)
                    .accessibilityIdentifier("SDK-02-text")
                TextField("Note for the driver", text: $note)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("SDK-02-note")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .outlined()
            .recordingMarker(marker)
            .accessibilityIdentifier("SDK-02-view")
            Readout("marker on the box: \(marker.rawValue)")
            Text("The SDK has no markers yet. The choice goes to Recording.swift, which marks nothing.")
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
    }
}

// MARK: - SDK-03

private struct NestedMarkers: View {
    @State private var inMasked = "Blue, size M"
    @State private var inUnmasked = "Gift wrap, please"

    var body: some View {
        Element(
            id: "SDK-03",
            title: "Nested overrides",
            note: "A marker holds for everything inside its view, until a view inside carries the other marker."
        ) {
            Caption("Mask outside, Unmask inside")
            VStack(alignment: .leading, spacing: 8) {
                line("Masked: this line is to be hidden.")
                VStack(alignment: .leading, spacing: 8) {
                    line("Unmasked inside: this line is to be recorded as it is.")
                    TextField("Unmasked input", text: $inMasked)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("SDK-03-unmasked-input")
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .outlined()
                .recordingMarker(.unmask)
                .accessibilityIdentifier("SDK-03-masked-unmasked")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .outlined()
            .recordingMarker(.mask)
            .accessibilityIdentifier("SDK-03-masked")

            Caption("Unmask outside, Mask inside")
            VStack(alignment: .leading, spacing: 8) {
                line("Unmasked: this line is to be recorded as it is.")
                TextField("Unmasked input", text: $inUnmasked)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("SDK-03-outer-input")
                line("Masked inside: this line is to be hidden.")
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .outlined()
                    .recordingMarker(.mask)
                    .accessibilityIdentifier("SDK-03-unmasked-masked")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .outlined()
            .recordingMarker(.unmask)
            .accessibilityIdentifier("SDK-03-unmasked")
            NoSDKLine()
                .padding(.top, 8)
        }
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .appFont(.bodyMedium)
            .foregroundStyle(Theme.onSurface)
    }
}

// MARK: - SDK-04

private struct CustomEvents: View {
    @State private var result = "Nothing sent yet"

    private func send(_ name: String, _ action: () -> Void) {
        action()
        result = Recording.isRecording ? "Sent: \(name)" : "Nothing sent: there is no recording to send it to."
    }

    var body: some View {
        Element(
            id: "SDK-04",
            title: "Send custom event",
            note: "A custom event carries a tag and a payload of the app's own. A timeline marker is an annotation, "
                + "which a player shows on its timeline. A full snapshot can be asked for at any time."
        ) {
            FlowLayout(spacing: 8) {
                Button("Custom event") { send("custom event demo-event", Recording.sendDemoEvent) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("SDK-04-custom-event")
                Button("Timeline marker") { send("timeline marker", Recording.addTimelineMarker) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SDK-04-marker")
                Button("Full snapshot") { send("request for a full snapshot", Recording.takeFullSnapshot) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SDK-04-snapshot")
            }
            .disabled(!Recording.available)
            Readout(result)
                .accessibilityIdentifier("SDK-04-result")
        }
    }
}

// MARK: - SDK-05

private struct LiveEventLog: View {
    var body: some View {
        Element(
            id: "SDK-05",
            title: "Live event log",
            note: "The newest events the recorder emitted, newest first. The log is to carry the Block marker, so that "
                + "it is recorded as a placeholder: without that, every new line would be a change to record, "
                + "and the log would record itself without end."
        ) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(Recording.eventCount) events, \(Recording.byteCount) B")
                    .appFont(.labelLarge)
                    .foregroundStyle(Theme.onSurface)
                    .accessibilityIdentifier("SDK-05-total")
                Text(Recording.recentEvents.isEmpty ? "No events yet." : Recording.recentEvents.joined(separator: "\n"))
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .recordingMarker(.block)
            .accessibilityIdentifier("SDK-05-log")
        }
    }
}

// MARK: - SDK-06

private struct ExportSession: View {
    @State private var result = "Not exported yet"
    @State private var file: URL?

    var body: some View {
        Element(
            id: "SDK-06",
            title: "Export session",
            note: "Writes the events of the current recording to a file, one wireframe-format event per line. "
                + "That is what the converter reads."
        ) {
            FlowLayout(spacing: 8) {
                Button("Export") {
                    file = Recording.export()
                    result = file?.path ?? "Nothing to export"
                }
                .buttonStyle(.borderedProminent)
                .disabled(!Recording.available)
                .accessibilityIdentifier("SDK-06-export")
                if let file {
                    // The way to get the file off a phone: AirDrop, Files or Mail.
                    ShareLink("Share the file", item: file)
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("SDK-06-share")
                }
            }
            Readout(result)
                .textSelection(.enabled)
                .accessibilityIdentifier("SDK-06-result")
        }
    }
}

// MARK: - SDK-07

/// The stress test: everything on the screen moves until the switch is turned off.
struct StressTestDemo: View {
    @State private var running = true

    var body: some View {
        DemoPage(title: "Stress test", id: "SDK-07-stress") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Move everything", isOn: $running)
                    .appFont(.bodyLarge)
                    .accessibilityIdentifier("SDK-07-run")
                Text("\(Recording.eventCount) events, \(Recording.byteCount) B")
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .outlined()
                .recordingMarker(.block)
                .accessibilityIdentifier("SDK-07-rates")
                StressBar(running: running)
                    .accessibilityIdentifier("SDK-07-progress")
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    ForEach(0..<2, id: \.self) { row in
                        GridRow {
                            ForEach(0..<4, id: \.self) { column in
                                StressTile(index: row * 4 + column, running: running)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
                .accessibilityIdentifier("SDK-07-tiles")
                StressList(running: running)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .background(Theme.background)
        }
    }
}

/// A bar that runs from end to end, again and again. Drawn by the app, so that it looks the
/// same on every system version.
private struct StressBar: View {
    let running: Bool

    var body: some View {
        TimelineView(.animation(paused: !running)) { context in
            let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.4) / 1.4
            GeometryReader { geometry in
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: geometry.size.width * 0.3)
                    .offset(x: geometry.size.width * (running ? phase * 1.3 - 0.3 : 0))
            }
        }
        .frame(height: 4)
        .background(Theme.surfaceContainerHighest, in: Capsule())
        .clipShape(Capsule())
        // The bar runs the same way in both layout directions, like the time it stands for.
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// A tile that turns, grows and changes colour, each tile at its own pace.
private struct StressTile: View {
    let index: Int
    let running: Bool

    var body: some View {
        TimelineView(.animation(paused: !running)) { context in
            let time = running ? context.date.timeIntervalSinceReferenceDate : 0
            let turn = time / (1.4 + Double(index) * 0.09) * 360
            let grow = running ? 0.9 + 0.2 * sin(time * .pi / (0.7 + Double(index) * 0.04)) : 1
            let mix = running ? 0.5 + 0.5 * sin(time * .pi / (1.0 + Double(index) * 0.06)) : 0
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.accentContainer)
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.blue)
                    .opacity(mix)
            }
            .frame(width: 56, height: 56)
            .scaleEffect(grow)
            .rotationEffect(.degrees(turn))
        }
        .frame(width: 64, height: 64)
    }
}

/// A list that scrolls by itself, down to its end and back up.
private struct StressList: View {
    let running: Bool

    private let rows = 200
    @State private var row = 0
    @State private var step = 1

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { number in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(number.isMultiple(of: 2) ? Theme.accent : Color.blue)
                                .frame(width: 10, height: 10)
                            Text("Row \(number + 1)")
                                .appFont(.bodyMedium)
                                .foregroundStyle(Theme.onSurface)
                            Spacer()
                            Text(formatPrice(1200 + number * 35))
                                .appFont(.bodyMedium)
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .id(number)
                    }
                }
            }
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .task(id: running) {
                // Four rows a second, and back again at either end.
                while running, !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(250))
                    if row + step < 0 || row + step >= rows {
                        step = -step
                    }
                    row += step
                    withAnimation(.linear(duration: 0.25)) {
                        proxy.scrollTo(row, anchor: .top)
                    }
                }
            }
            .accessibilityIdentifier("SDK-07-list")
        }
    }
}
