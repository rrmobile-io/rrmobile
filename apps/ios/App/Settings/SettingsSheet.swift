import SwiftUI

/// Settings and SDK panel, reachable from every screen.
///
/// The settings change how every screen renders (THM-02 to THM-04). The SDK panel holds the
/// controls a tester wants on any screen: the state of the recording, the buttons of SDK-01,
/// and a custom event. There is no iOS SDK yet, so the controls are on screen and do nothing.
struct SettingsSheet: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    private let sizes = DynamicTypeSize.allCases

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section("Theme") {
                    Picker("Theme", selection: $settings.themeMode) {
                        ForEach(ThemeMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("THM-02-theme")

                    Toggle(isOn: $settings.rightToLeft) {
                        Text("Right-to-left layout")
                        Text("Mirrors every screen.")
                    }
                    .accessibilityIdentifier("THM-04-rtl")
                }

                Section {
                    Toggle(isOn: followsSystemSize) {
                        Text("Follow the phone")
                        Text("Uses the text size from the Settings app.")
                    }
                    .accessibilityIdentifier("THM-03-system")

                    if settings.textSize != nil {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(settings.textSize?.label ?? "")
                                .appFont(.titleSmall)
                            Slider(value: sizeIndex, in: 0...Double(sizes.count - 1), step: 1) {
                                Text("Text size")
                            } minimumValueLabel: {
                                Image(systemName: "textformat.size.smaller")
                            } maximumValueLabel: {
                                Image(systemName: "textformat.size.larger")
                            }
                            .accessibilityIdentifier("THM-03-text-size")
                        }
                    }
                } header: {
                    Text("Text size")
                }

                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(Recording.statusText, systemImage: "record.circle")
                            .appFont(.bodyMedium)
                            .foregroundStyle(Theme.onSurfaceVariant)
                        HStack(spacing: 8) {
                            ForEach(["Start", "Pause", "Resume", "Stop"], id: \.self) { title in
                                Button(title) {
                                    switch title {
                                    case "Start": Recording.start()
                                    case "Pause": Recording.pause()
                                    case "Resume": Recording.resume()
                                    default: Recording.stop()
                                    }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(!Recording.available)
                                .accessibilityIdentifier("SDK-01-\(title.lowercased())")
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }

                    Button("Custom event") {
                        Recording.sendDemoEvent()
                    }
                    .disabled(!Recording.available)
                    .accessibilityIdentifier("SDK-04-custom-event")

                    Button("All SDK controls") {
                        dismiss()
                        router.open("catalog/SDK")
                    }
                    .disabled(!CatalogSections.all.contains { $0.code == "SDK" && $0.built })
                    .accessibilityIdentifier("SETTINGS-sdk-controls")
                } header: {
                    Text("SDK panel")
                } footer: {
                    Text("The controls work once the iOS SDK exists. The rest are in the catalog's SDK section.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("SETTINGS-done")
                }
            }
        }
        .accessibilityIdentifier("SETTINGS")
    }

    private var followsSystemSize: Binding<Bool> {
        Binding(
            get: { settings.textSize == nil },
            set: { settings.textSize = $0 ? nil : .large }
        )
    }

    private var sizeIndex: Binding<Double> {
        Binding(
            get: { Double(sizes.firstIndex(of: settings.textSize ?? .large) ?? 3) },
            set: { settings.textSize = sizes[Int($0.rounded())] }
        )
    }
}
