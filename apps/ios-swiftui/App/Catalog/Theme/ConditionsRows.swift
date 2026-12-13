import SwiftUI

// Rows THM-05 to THM-07, THM-51 and THM-52 of the section "Theme and conditions".

// MARK: - THM-05

struct WindowSizeRow: View {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    @State private var rowWidth: CGFloat = 0

    private var windowSize: CGSize? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.keyWindow?.bounds.size
    }

    var body: some View {
        Element(
            id: "THM-05",
            title: "Rotation and window size",
            note: "Turn the phone. The window changes its size, and with it the size classes. On an iPad, Split View and "
                + "Stage Manager change the window's size with no rotation at all."
        ) {
            Readout("size classes: width \(name(horizontal)), height \(name(vertical))")
                .accessibilityIdentifier("THM-05-classes")
            Readout(windowText)
                .accessibilityIdentifier("THM-05-window")
            Readout("this row: \(Int(rowWidth)) points wide")

            Caption("Three blocks: in a column, and in a row when the height is compact")
            let layout = vertical == .compact
                ? AnyLayout(HStackLayout(spacing: 8))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            layout {
                Block("Photos", tone: .strong)
                Block("Details", tone: .accent)
                Block("Reviews")
            }
            .accessibilityIdentifier("THM-05-blocks")

            Caption("ViewThatFits: the wide version only where there is room for it")
            ViewThatFits(in: .horizontal) {
                Block("Wide: this version needs 560 points of width", tone: .accent)
                    .frame(minWidth: 560, alignment: .leading)
                Block("Narrow: there is no room for the wide version")
            }
            .accessibilityIdentifier("THM-05-fits")
        }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { width in
            rowWidth = width
        }
    }

    private var windowText: String {
        guard let size = windowSize else { return "window: unknown" }
        let turned = size.width > size.height ? "landscape" : "portrait"
        return "window: \(Int(size.width)) x \(Int(size.height)) points, \(turned)"
    }

    private func name(_ sizeClass: UserInterfaceSizeClass?) -> String {
        switch sizeClass {
        case .compact: "compact"
        case .regular: "regular"
        default: "unknown"
        }
    }
}

// MARK: - THM-06

struct LifecycleRow: View {
    @Environment(\.scenePhase) private var phase
    @SceneStorage("THM-06-note") private var note = ""
    @SceneStorage("THM-06-count") private var count = 0
    @State private var changes: [String] = []

    var body: some View {
        Element(
            id: "THM-06",
            title: "App lifecycle",
            note: "The scene is active, inactive or in the background. Go to the Home screen or open the app switcher, "
                + "and come back: the changes are listed here."
        ) {
            Readout("scenePhase: \(name(phase))")
                .accessibilityIdentifier("THM-06-phase")
            Caption("The last changes, newest first")
            if changes.isEmpty {
                Readout("none yet")
            }
            ForEach(changes, id: \.self) { change in
                Readout(change)
            }

            Caption("@SceneStorage: the system keeps these two with the scene, and gives them back to a new process")
            TextField("A note that is kept", text: $note)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("THM-06-note")
            Stepper("A number that is kept: \(String(count))", value: $count, in: 0...99)
                .accessibilityIdentifier("THM-06-count")
            Text(
                "To see it: change both, go to the Home screen, stop the app from Xcode and open it again. "
                    + "Swiping the app away in the app switcher throws the scene's state away."
            )
            .appFont(.bodySmall)
            .foregroundStyle(Theme.onSurfaceVariant)
        }
        .onChange(of: phase) { old, new in
            let time = Date.now.formatted(date: .omitted, time: .standard)
            changes.insert("\(time)  \(name(old)) to \(name(new))", at: 0)
            changes = Array(changes.prefix(6))
        }
    }

    private func name(_ phase: ScenePhase) -> String {
        switch phase {
        case .active: "active"
        case .inactive: "inactive"
        case .background: "background"
        @unknown default: "unknown"
        }
    }
}

// MARK: - THM-07

struct VoiceOverRow: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var saved = false
    @State private var rating = 3

    var body: some View {
        Element(
            id: "THM-07",
            title: "VoiceOver",
            note: "What each view says is set by the app. The frame VoiceOver draws around the view it is on, and the "
                + "speech, are the system's: they are above the app, not in it."
        ) {
            Readout("VoiceOver: \(voiceOver ? "on" : "off")")
                .accessibilityIdentifier("THM-07-voiceover")

            Caption("accessibilityAddTraits(.isHeader): read as a heading")
            Text("Delivery")
                .appFont(.titleMedium)
                .foregroundStyle(Theme.onSurface)
                .accessibilityAddTraits(.isHeader)

            Caption("A button with a symbol and no text: accessibilityLabel gives it a name")
            Button {
                saved.toggle()
            } label: {
                Image(systemName: saved ? "bookmark.fill" : "bookmark")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(saved ? "Remove from saved items" : "Save for later")
            .accessibilityIdentifier("THM-07-save")

            Caption("accessibilityElement(children: .combine): three views read as one. The symbol is hidden from VoiceOver")
            HStack(spacing: 12) {
                Image(systemName: "shippingbox.fill")
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Order 1042")
                        .appFont(.titleSmall)
                        .foregroundStyle(Theme.onSurface)
                    Text("Arrives on Tuesday")
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                Spacer()
            }
            .padding(12)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("THM-07-combined")

            Caption("An adjustable element: five stars read as one value, changed by swiping up and down")
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { star in
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(.title3)
                        .foregroundStyle(star <= rating ? Theme.accent : Theme.outline)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            rating = star
                        }
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Rating")
            .accessibilityValue("\(rating) of 5")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: rating = min(rating + 1, 5)
                case .decrement: rating = max(rating - 1, 1)
                @unknown default: break
                }
            }
            .accessibilityIdentifier("THM-07-rating")
            Readout("rating: \(rating) of 5")
        }
    }
}

// MARK: - THM-51

struct DisplaySettingsRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.legibilityWeight) private var weight
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate
    @State private var moved = false

    var body: some View {
        Element(
            id: "THM-51",
            title: "Accessibility display settings",
            note: "Five switches of the Settings app, under Accessibility. The app reads them from the environment, "
                + "and each sample below follows one of them."
        ) {
            Readout("Reduce Motion: \(onOff(reduceMotion))")
            Readout("Reduce Transparency: \(onOff(reduceTransparency))")
            Readout("Increase Contrast: \(onOff(contrast == .increased))")
                .accessibilityIdentifier("THM-51-contrast")
            Readout("Bold Text: \(onOff(weight == .bold))")
            Readout("Differentiate Without Color: \(onOff(differentiate))")

            Caption("Reduce Motion: the box slides across, or with the setting on it only fades")
            GesturePad(height: 64) {
                Swatch(side: 40)
                    .offset(x: reduceMotion ? 0 : (moved ? 110 : -110))
                    .opacity(reduceMotion && moved ? 0.3 : 1)
            }
            Button(reduceMotion ? "Fade" : "Slide") {
                withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(response: 0.5, dampingFraction: 0.6)) {
                    moved.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("THM-51-move")

            Caption("Reduce Transparency: a material over stripes, or with the setting on a solid colour")
            ZStack {
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { index in
                        (index.isMultiple(of: 2) ? Theme.accent : Color.blue)
                    }
                }
                Text("The panel over the stripes")
                    .appFont(.labelMedium)
                    .foregroundStyle(Theme.onSurface)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background {
                        if reduceTransparency {
                            RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                                .fill(Theme.surfaceContainer)
                        } else {
                            RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                                .fill(.ultraThinMaterial)
                        }
                    }
            }
            .contentFrame(height: 72)

            Caption("Differentiate Without Color adds a symbol to the dot. Increase Contrast makes the outline heavier")
            HStack(spacing: 8) {
                status("In stock", color: .green, symbol: "checkmark")
                status("Sold out", color: .red, symbol: "xmark")
            }

            Caption("Bold Text: text in a system font follows by itself")
            Text("Order 1042 arrives on Tuesday.")
                .font(.body)
                .foregroundStyle(Theme.onSurface)
        }
    }

    private func status(_ text: String, color: Color, symbol: String) -> some View {
        HStack(spacing: 6) {
            if differentiate {
                Image(systemName: symbol)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
            }
            Text(text)
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurface)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .overlay {
            Capsule()
                .strokeBorder(Theme.outline, lineWidth: contrast == .increased ? 2 : 1)
        }
    }

    private func onOff(_ value: Bool) -> String {
        value ? "on" : "off"
    }
}

// MARK: - THM-52

struct LocaleRow: View {
    private static let locales = ["en_US", "en_GB", "de_DE", "fr_FR", "ar_EG", "hi_IN", "ja_JP"]
    private static let calendars: [(String, Calendar.Identifier)] = [
        ("Gregorian", .gregorian), ("Islamic, Umm al-Qura", .islamicUmmAlQura), ("Japanese", .japanese), ("Buddhist", .buddhist),
    ]
    private static let zones = ["UTC", "America/Los_Angeles", "Europe/Berlin", "Asia/Kolkata", "Asia/Tokyo"]

    @State private var locale = "en_US"
    @State private var calendar = 0
    @State private var zone = "UTC"

    var body: some View {
        Element(
            id: "THM-52",
            title: "Locale",
            note: "One moment and two numbers, written for the locale, calendar and time zone picked here. "
                + "The three are set in the environment of the box, and the text in it reads them from there."
        ) {
            choice("Locale", selection: $locale, id: "THM-52-locale") {
                ForEach(Self.locales, id: \.self) { identifier in
                    Text(identifier).tag(identifier)
                }
            }
            choice("Calendar", selection: $calendar, id: "THM-52-calendar") {
                ForEach(Self.calendars.indices, id: \.self) { index in
                    Text(Self.calendars[index].0).tag(index)
                }
            }
            choice("Time zone", selection: $zone, id: "THM-52-zone") {
                ForEach(Self.zones, id: \.self) { identifier in
                    Text(identifier).tag(identifier)
                }
            }
            LocaleSample()
                .environment(\.locale, Locale(identifier: locale))
                .environment(\.calendar, Calendar(identifier: Self.calendars[calendar].1))
                .environment(\.timeZone, TimeZone(identifier: zone) ?? .gmt)
                .accessibilityIdentifier("THM-52-sample")
        }
    }

    private func choice<Value: Hashable, Options: View>(
        _ title: String,
        selection: Binding<Value>,
        id: String,
        @ViewBuilder options: () -> Options
    ) -> some View {
        HStack {
            Text(title)
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurface)
            Spacer()
            Picker(title, selection: selection, content: options)
                .pickerStyle(.menu)
                .accessibilityIdentifier(id)
        }
    }
}

/// Writes one fixed moment and two numbers in the locale, calendar and time zone of its environment.
private struct LocaleSample: View {
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone

    /// 13 December 2026, 14:30 in UTC.
    private let moment = Date(timeIntervalSince1970: 1_797_172_200)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            line("Date", moment.formatted(dateStyle.year().month(.wide).day().weekday(.wide)))
            line("Time", moment.formatted(dateStyle.hour().minute().timeZone()))
            line("Number", 1_234_567.891.formatted(.number.locale(locale)))
            line("Price", 1299.5.formatted(.currency(code: "USD").locale(locale)))
            line("Percent", 0.256.formatted(.percent.locale(locale)))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
    }

    private var dateStyle: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }

    private func line(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
            Text(verbatim: value)
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurface)
        }
    }
}
