import UIKit

/// The UIKit catalog's section "SDK controls" (SDK): the controls of the SDK under test. Start,
/// pause, resume and stop; markers on one view and nested markers; custom events; the live
/// event log; the export of a recording; and a stress test.
///
/// Rows SDK-01 to SDK-07 mirror the SwiftUI section's rows, and call `Recording` as they do:
/// it is the one file that talks to the SDK. SDK-U01, markers set in a storyboard, waits for the
/// SDK's UIKit markers. Until then `recordingMarker(_:)` on a UIKit view marks nothing, so the
/// markers of SDK-02, SDK-03 and SDK-05 are in place but have no effect yet.
final class UKSDKSectionController: UKSectionController, UKCatalogSection {
    static let code = "SDK"
    static let title = "SDK controls"
    static let elementCount = 7
    static let built = true

    static var demos: [String: () -> UIViewController] {
        ["SDK-07-stress": { UKSDKStressController() }]
    }

    /// Observers of the recording's state that the rows keep while the section shows.
    private var keep: [AnyObject] = []

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(sessionRow())
        add(markerRow())
        add(nestedMarkersRow())
        add(customEventsRow())
        add(eventLogRow())
        add(exportRow())
        add(stressRow())
    }

    // MARK: - SDK-01

    /// The four calls that start and end a recording, and what the recording is now.
    private func sessionRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-01",
            title: "Start, pause, resume, stop",
            note: "Pause closes the recording for now, and Resume carries on under the same recording. After Stop, the next Start begins a new recording. The settings panel has the same four buttons."
        )
        let status = UKSDKStatusLine(style: .titleSmall, color: UKTheme.onSurface)
        status.accessibilityIdentifier = "SDK-01-status"
        row.add(status, fullWidth: true)
        let buttons = [
            ukButton("Start", style: .borderedProminent(), id: "SDK-01-start") { Recording.start() },
            ukButton("Pause", id: "SDK-01-pause") { Recording.pause() },
            ukButton("Resume", id: "SDK-01-resume") { Recording.resume() },
            ukButton("Stop", id: "SDK-01-stop") { Recording.stop() },
        ]
        buttons.forEach { $0.isEnabled = Recording.available }
        let flow = UKOVLFlowRow(buttons)
        row.add(UKPaddingView(flow, insets: NSDirectionalEdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0)), fullWidth: true)
        row.caption("Recordings are sent to")
        let server = UKReadout(Recording.serverURL)
        server.accessibilityIdentifier = "SDK-01-server"
        row.add(server)
        row.caption("Recording ID")
        let id = UKReadout()
        id.accessibilityIdentifier = "SDK-01-recording-id"
        row.add(id)
        keep.append(UKObserver { [weak id] in
            id?.text = Recording.recordingID ?? "none yet"
        })
        return row
    }

    // MARK: - SDK-02

    /// One marker on one view: Mask hides its text and what is typed, Unmask records both.
    private func markerRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-02",
            title: "Mask this view, unmask this view",
            note: "A marker tells the recorder what to do with one view and everything in it: Mask hides its text and what is typed, Unmask records both as they are. On UIKit views the markers mark nothing yet: the SDK has no UIKit markers."
        )
        let markers: [RecordingMarker] = [.none, .mask, .unmask]
        let picker = UISegmentedControl(items: markers.map(\.rawValue))
        picker.selectedSegmentIndex = 0
        picker.accessibilityIdentifier = "SDK-02-marker"
        row.add(picker, fullWidth: true)

        let text = UKLabel("Order 1042 is on its way.", style: .bodyLarge)
        text.recordingIdentifier("SDK-02-text")
        let note = Self.field("Leave it with the neighbor at number 12", placeholder: "Note for the driver")
        note.recordingIdentifier("SDK-02-note")
        let box = UKSDKOutlinedBox(UIStackView([text, note], spacing: 8), padding: 16)
        box.recordingIdentifier("SDK-02-view")
        row.add(box, fullWidth: true)
        let readout = UKReadout("marker on the box: \(RecordingMarker.none.rawValue)")
        row.add(readout)
        picker.addAction(UIAction { [weak picker, weak box, weak readout] _ in
            let marker = markers[picker?.selectedSegmentIndex ?? 0]
            box?.recordingMarker(marker)
            readout?.text = "marker on the box: \(marker.rawValue)"
        }, for: .valueChanged)
        return row
    }

    // MARK: - SDK-03

    /// Markers inside markers: the nearest one holds.
    private func nestedMarkersRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-03",
            title: "Nested overrides",
            note: "A marker holds for everything inside its view, until a view inside carries the other marker."
        )
        row.caption("Mask outside, Unmask inside")
        let innerInput = Self.field("Blue, size M", placeholder: "Unmasked input")
        innerInput.recordingIdentifier("SDK-03-unmasked-input")
        let inner = UKSDKOutlinedBox(UIStackView([Self.line("Unmasked inside: this line is to be recorded as it is."), innerInput], spacing: 8), padding: 12)
        inner.recordingMarker(.unmask)
        inner.recordingIdentifier("SDK-03-masked-unmasked")
        let outer = UKSDKOutlinedBox(UIStackView([Self.line("Masked: this line is to be hidden."), inner], spacing: 8), padding: 16)
        outer.recordingMarker(.mask)
        outer.recordingIdentifier("SDK-03-masked")
        row.add(outer, fullWidth: true)

        row.caption("Unmask outside, Mask inside")
        let outerInput = Self.field("Gift wrap, please", placeholder: "Unmasked input")
        outerInput.recordingIdentifier("SDK-03-outer-input")
        let masked = UKSDKOutlinedBox(Self.line("Masked inside: this line is to be hidden."), padding: 12)
        masked.recordingMarker(.mask)
        masked.recordingIdentifier("SDK-03-unmasked-masked")
        let unmasked = UKSDKOutlinedBox(UIStackView([Self.line("Unmasked: this line is to be recorded as it is."), outerInput, masked], spacing: 8), padding: 16)
        unmasked.recordingMarker(.unmask)
        unmasked.recordingIdentifier("SDK-03-unmasked")
        row.add(unmasked, fullWidth: true)
        row.add(UKPaddingView(UKSDKStatusLine(style: .bodySmall, color: UKTheme.onSurfaceVariant), insets: NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0)), fullWidth: true)
        return row
    }

    private static func line(_ text: String) -> UKLabel {
        UKLabel(text, style: .bodyMedium)
    }

    private static func field(_ text: String, placeholder: String) -> UITextField {
        let field = UITextField()
        field.text = text
        field.placeholder = placeholder
        field.borderStyle = .roundedRect
        field.font = AppTextStyle.bodyLarge.uiFont
        field.adjustsFontForContentSizeCategory = true
        field.textColor = UKTheme.onSurface
        field.backgroundColor = UKTheme.surfaceContainerLowest
        return field
    }

    // MARK: - SDK-04

    /// Events of the app's own in the recording: a custom event, a timeline marker and a full
    /// snapshot asked for at any time.
    private func customEventsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-04",
            title: "Send custom event",
            note: "A custom event carries a tag and a payload of the app's own. A timeline marker is an annotation, which a player shows on its timeline. A full snapshot can be asked for at any time."
        )
        let result = UKReadout("Nothing sent yet")
        result.accessibilityIdentifier = "SDK-04-result"
        func send(_ name: String, _ action: () -> Void) {
            action()
            result.text = Recording.isRecording ? "Sent: \(name)" : "Nothing sent: there is no recording to send it to."
        }
        let buttons = [
            ukButton("Custom event", style: .borderedProminent(), id: "SDK-04-custom-event") { send("custom event demo-event", Recording.sendDemoEvent) },
            ukButton("Timeline marker", id: "SDK-04-marker") { send("timeline marker", Recording.addTimelineMarker) },
            ukButton("Full snapshot", id: "SDK-04-snapshot") { send("request for a full snapshot", Recording.takeFullSnapshot) },
        ]
        buttons.forEach { $0.isEnabled = Recording.available }
        row.add(UKOVLFlowRow(buttons), fullWidth: true)
        row.add(result)
        return row
    }

    // MARK: - SDK-05

    /// The newest events the recorder emitted. The log carries the Block marker, so that it is
    /// recorded as a placeholder and does not record itself without end.
    private func eventLogRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-05",
            title: "Live event log",
            note: "The newest events the recorder emitted, newest first. The log is to carry the Block marker, so that it is recorded as a placeholder: without that, every new line would be a change to record, and the log would record itself without end."
        )
        let total = UKLabel(style: .labelLarge)
        total.accessibilityIdentifier = "SDK-05-total"
        let lines = UILabel()
        lines.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .monospacedSystemFont(ofSize: 13, weight: .regular))
        lines.adjustsFontForContentSizeCategory = true
        lines.textColor = UKTheme.onSurfaceVariant
        lines.numberOfLines = 0
        let column = UIStackView([total, lines], spacing: 6, alignment: .leading)
        let log = UKOVLBox(column)
        log.heightAnchor.constraint(greaterThanOrEqualToConstant: 120).isActive = true
        log.recordingMarker(.block)
        log.recordingIdentifier("SDK-05-log")
        row.add(log, fullWidth: true)
        keep.append(UKObserver { [weak total, weak lines] in
            total?.text = "\(Recording.eventCount) events, \(Recording.byteCount) B"
            let recent = Recording.recentEvents
            lines?.text = recent.isEmpty ? "No events yet." : recent.joined(separator: "\n")
        })
        return row
    }

    // MARK: - SDK-06

    /// The recording written to a file, one wireframe-format event per line: what the
    /// converter reads.
    private func exportRow() -> UKElementRow {
        let row = UKElementRow(
            id: "SDK-06",
            title: "Export session",
            note: "Writes the events of the current recording to a file, one wireframe-format event per line. That is what the converter reads."
        )
        // A text view, not a label, so that the path can be selected and copied.
        let result = UITextView()
        result.text = "Not exported yet"
        result.isEditable = false
        result.isSelectable = true
        result.isScrollEnabled = false
        result.backgroundColor = .clear
        result.textContainerInset = .zero
        result.textContainer.lineFragmentPadding = 0
        result.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .monospacedSystemFont(ofSize: 13, weight: .regular))
        result.adjustsFontForContentSizeCategory = true
        result.textColor = UKTheme.onSurfaceVariant
        result.accessibilityIdentifier = "SDK-06-result"
        var file: URL?
        let share = ukButton("Share the file", id: "SDK-06-share") {}
        share.isHidden = true
        share.addAction(UIAction { [weak self, weak share] _ in
            guard let self, let file else { return }
            // The way to get the file off a phone: AirDrop, Files or Mail.
            let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = share
            ukOVLPresent(sheet)
        }, for: .primaryActionTriggered)
        let export = ukButton("Export", style: .borderedProminent(), id: "SDK-06-export") {}
        export.isEnabled = Recording.available
        let flow = UKOVLFlowRow([export, share])
        export.addAction(UIAction { [weak result, weak share, weak flow] _ in
            file = Recording.export()
            result?.text = file?.path ?? "Nothing to export"
            share?.isHidden = file == nil
            flow?.invalidateIntrinsicContentSize()
            flow?.setNeedsLayout()
        }, for: .primaryActionTriggered)
        row.add(flow, fullWidth: true)
        row.add(result, fullWidth: true)
        return row
    }

    // MARK: - SDK-07

    /// A screen where everything moves at once: how many events and bytes the recorder emits
    /// each second when nothing is still.
    private func stressRow() -> UKElementRow {
        UKElementRow(
            id: "SDK-07",
            title: "Stress test",
            note: "A screen where everything moves at once: animations, an endless progress bar and a list that scrolls by itself. With the SDK, it shows how many events and bytes the recorder emits each second."
        )
        .add(UKDemoLink("Open the stress test", id: "SDK-07-stress"), fullWidth: true)
    }
}

/// The state of the recording in one line, with the record symbol. It follows the recording.
final class UKSDKStatusLine: UIView {
    private var observer: UKObserver?

    init(style: AppTextStyle, color: UIColor) {
        super.init(frame: .zero)
        let symbol = UIImageView(image: UIImage(systemName: "record.circle", withConfiguration: UIImage.SymbolConfiguration(font: style.uiFont)))
        symbol.tintColor = color
        symbol.setContentHuggingPriority(.required, for: .horizontal)
        symbol.adjustsImageSizeForAccessibilityContentSizeCategory = true
        let label = UKLabel(style: style, color: color)
        let stack = UIStackView([symbol, label], axis: .horizontal, spacing: 6, alignment: .firstBaseline)
        addSubview(stack)
        stack.pin(to: self)
        isAccessibilityElement = true
        observer = UKObserver { [weak self, weak label] in
            let text = Recording.statusText
            label?.text = text
            self?.accessibilityLabel = text
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }
}

/// A box with a dashed outline around its content, as the SwiftUI rows' `outlined()` draws.
final class UKSDKOutlinedBox: UIView {
    private let border = CAShapeLayer()

    init(_ content: UIView, padding: CGFloat) {
        super.init(frame: .zero)
        addSubview(content)
        content.pin(to: self, insets: NSDirectionalEdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding))
        border.fillColor = nil
        border.lineWidth = 1
        border.lineDashPattern = [4, 3]
        layer.addSublayer(border)
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self]) { (self: Self, _: UITraitCollection) in
            self.border.strokeColor = UKTheme.outline.resolvedColor(with: self.traitCollection).cgColor
        }
        border.strokeColor = UKTheme.outline.resolvedColor(with: traitCollection).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    override func layoutSubviews() {
        super.layoutSubviews()
        border.frame = bounds
        border.path = UIBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
    }
}
