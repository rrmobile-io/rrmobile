import SwiftUI

/// Catalog section THM: theme and conditions. Rows THM-01 to THM-07, THM-51 and THM-52.
///
/// The conditions under which every other screen is drawn: the system's design, the colour
/// scheme, the text size, the layout direction, the window, the app's lifecycle and the
/// accessibility settings. Each row shows the value now in force and a sample that follows it.
struct ThemeSectionScreen: View {
    var body: some View {
        SectionPage(title: "Theme and conditions", code: "THM") {
            DesignLook()
            SchemeAndTint()
            TextSizes()
            Directions()
            WindowSizeRow()
            LifecycleRow()
            VoiceOverRow()
            DisplaySettingsRow()
            LocaleRow()
        }
    }
}

// MARK: - THM-01

private struct DesignLook: View {
    @State private var on = true
    @State private var amount = 0.5
    @State private var choice = 0

    /// True when the app asked, in its Info.plist, to keep the older look on iOS 26.
    private var keepsOlderLook: Bool {
        Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? Bool ?? false
    }

    private var look: String {
        if #available(iOS 26, *), !keepsOlderLook {
            "Liquid Glass"
        } else {
            "the older look"
        }
    }

    var body: some View {
        Element(
            id: "THM-01",
            title: "Liquid Glass or the older look",
            note: "The system picks the design it draws: Liquid Glass from iOS 26, the older look before. An app cannot "
                + "switch while it runs. An app can keep the older look on iOS 26 with the Info.plist key "
                + "UIDesignRequiresCompatibility, which this app does not set."
        ) {
            Readout("iOS \(UIDevice.current.systemVersion): \(look)")
                .accessibilityIdentifier("THM-01-look")
            Readout("UIDesignRequiresCompatibility: \(keepsOlderLook ? "yes" : "not set")")

            Caption("System controls, which differ most between the two looks")
            VStack(alignment: .leading, spacing: 12) {
                FlowLayout(spacing: 8) {
                    Button("Bordered") {}
                        .buttonStyle(.bordered)
                    Button("Prominent") {}
                        .buttonStyle(.borderedProminent)
                    if #available(iOS 26, *) {
                        Button("Glass") {}
                            .buttonStyle(.glass)
                    }
                }
                Toggle("A switch", isOn: $on)
                    .accessibilityIdentifier("THM-01-switch")
                Slider(value: $amount)
                    .accessibilityIdentifier("THM-01-slider")
                Picker("A segmented control", selection: $choice) {
                    Text("One").tag(0)
                    Text("Two").tag(1)
                    Text("Three").tag(2)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("THM-01-segments")
            }
            .padding(12)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        }
    }
}

// MARK: - THM-02

private struct SchemeAndTint: View {
    private enum Tint: String, CaseIterable {
        case blue = "Blue"
        case orange = "Orange"
        case green = "Green"
        case pink = "Pink"

        var color: Color {
            switch self {
            case .blue: .blue
            case .orange: .orange
            case .green: .green
            case .pink: .pink
            }
        }
    }

    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme
    @State private var tint = Tint.orange
    @State private var on = true
    @State private var amount = 0.6

    private let colors: [(String, Color)] = [
        ("background", Theme.background),
        ("surfaceContainer", Theme.surfaceContainer),
        ("primary", Theme.primary),
        ("accent", Theme.accent),
        ("accentContainer", Theme.accentContainer),
        ("error", Theme.error),
    ]

    var body: some View {
        @Bindable var settings = settings
        Element(
            id: "THM-02",
            title: "Light, dark, tint",
            note: "Both change while the app runs. The colour scheme is for the whole app, and the settings panel has the same switch. "
                + "The tint here is for one box."
        ) {
            Caption("preferredColorScheme")
            Picker("Theme", selection: $settings.themeMode) {
                ForEach(ThemeMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("THM-02-theme")
            Readout("colorScheme in the environment: \(colorScheme == .dark ? "dark" : "light")")
                .accessibilityIdentifier("THM-02-scheme")

            Caption("Six of the app's colours in this scheme")
            FlowLayout(spacing: 8) {
                ForEach(colors, id: \.0) { name, color in
                    VStack(alignment: .leading, spacing: 4) {
                        RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous)
                            .fill(color)
                            .frame(width: 104, height: 40)
                            .overlay {
                                RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous)
                                    .strokeBorder(Theme.outlineVariant, lineWidth: 1)
                            }
                        Text(name)
                            .appFont(.labelSmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
                    .frame(width: 104, alignment: .leading)
                }
            }

            Caption("tint")
            Picker("Tint", selection: $tint) {
                ForEach(Tint.allCases, id: \.self) { tint in
                    Text(tint.rawValue).tag(tint)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("THM-02-tint")
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Button("Prominent") {}
                        .buttonStyle(.borderedProminent)
                    Button("Bordered") {}
                        .buttonStyle(.bordered)
                    Button("Plain text") {}
                }
                Toggle("A switch", isOn: $on)
                Slider(value: $amount)
                ProgressView(value: amount)
            }
            .tint(tint.color)
            .padding(12)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityIdentifier("THM-02-tinted")
        }
    }
}

// MARK: - THM-03

private struct TextSizes: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        @Bindable var settings = settings
        Element(
            id: "THM-03",
            title: "Text size",
            note: "The phone's text size has twelve steps, the last five for accessibility. The app can also force one, "
                + "here and in the settings panel."
        ) {
            Readout("dynamicTypeSize in the environment: \(size.label)")
                .accessibilityIdentifier("THM-03-size")
            Picker("Text size of the app", selection: $settings.textSize) {
                Text("Follow the phone").tag(DynamicTypeSize?.none)
                ForEach(DynamicTypeSize.allCases, id: \.self) { size in
                    Text(size.label).tag(DynamicTypeSize?.some(size))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("THM-03-picker")

            Caption("Every step: the same body text, each line set to one step with dynamicTypeSize")
            VStack(alignment: .leading, spacing: 10) {
                ForEach(DynamicTypeSize.allCases, id: \.self) { step in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.label)
                            .font(.caption2)
                            .foregroundStyle(Theme.onSurfaceVariant)
                            .dynamicTypeSize(.large)
                        Text("Order 1042")
                            .font(.body)
                            .foregroundStyle(Theme.onSurface)
                            .dynamicTypeSize(step)
                    }
                }
            }
            .accessibilityIdentifier("THM-03-steps")
        }
    }
}

// MARK: - THM-04

private struct Directions: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        @Bindable var settings = settings
        Element(
            id: "THM-04",
            title: "Layout direction",
            note: "Right to left turns rows around, moves leading text to the right and mirrors symbols that point "
                + "forward. Prices and photos stay as they are."
        ) {
            Readout("layoutDirection in the environment: \(direction == .rightToLeft ? "right to left" : "left to right")")
                .accessibilityIdentifier("THM-04-direction")
            Toggle("Right to left, for the whole app", isOn: $settings.rightToLeft)
                .accessibilityIdentifier("THM-04-rtl")

            Caption("One card, set left to right")
            DirectionCard()
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("THM-04-ltr")
            Caption("The same card, set right to left")
            DirectionCard()
                .environment(\.layoutDirection, .rightToLeft)
                .accessibilityIdentifier("THM-04-rtl-card")
        }
    }
}

private struct DirectionCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "shippingbox.fill")
                    .foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Order 1042")
                        .appFont(.titleSmall)
                        .foregroundStyle(Theme.onSurface)
                    Text("Arrives on Tuesday")
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                Spacer()
                Text("$77.50")
                    .appFont(.titleSmall)
                    .foregroundStyle(Theme.onSurface)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            ProgressView(value: 0.3)
            Label("Track the parcel", systemImage: "arrow.forward")
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurface)
        }
        .padding(12)
        .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
    }
}
