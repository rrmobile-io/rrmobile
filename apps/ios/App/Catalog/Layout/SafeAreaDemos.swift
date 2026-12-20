import SwiftUI

// The screens that row LAY-13 opens. The safe area belongs to a whole screen, so each of
// these needs the status bar, the navigation bar and the home indicator around it.

// MARK: - LAY-13-edge

/// A background that ignores the safe area, with content that stays inside it.
struct EdgeToEdgeDemo: View {
    @State private var contentIgnores = false

    var body: some View {
        DemoPage(title: "Edge to edge", id: "LAY-13-edge") {
            GeometryReader { proxy in
                let insets = proxy.safeAreaInsets
                ZStack {
                    LinearGradient(
                        colors: [Theme.accent, Theme.accentContainer, Theme.primaryContainer],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea()
                    .accessibilityIdentifier("LAY-13-edge-background")
                    VStack(spacing: 0) {
                        marker("The top of the content")
                        Spacer()
                        VStack(alignment: .leading, spacing: 8) {
                            Text("The gradient has ignoresSafeArea: it runs under the navigation bar, the island and the home indicator. The two labels stay inside the safe area.")
                                .appFont(.bodyMedium)
                                .foregroundStyle(Theme.onSurface)
                            Readout("top \(Int(insets.top)) · bottom \(Int(insets.bottom)) · leading \(Int(insets.leading)) · trailing \(Int(insets.trailing))")
                            Toggle("The labels ignore the safe area too", isOn: $contentIgnores)
                                .appFont(.bodyMedium)
                                .foregroundStyle(Theme.onSurface)
                                .accessibilityIdentifier("LAY-13-edge-toggle")
                        }
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                        .padding(.horizontal, 24)
                        Spacer()
                        marker("The bottom of the content")
                    }
                    .ignoresSafeArea(contentIgnores ? .all : [], edges: .vertical)
                    .animation(.snappy, value: contentIgnores)
                }
            }
        }
    }

    private func marker(_ text: String) -> some View {
        Text(text)
            .appFont(.labelMedium)
            .foregroundStyle(Theme.onPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            // A color given as a background runs into the safe area unless it is told not to.
            .background(Theme.primary, ignoresSafeAreaEdges: [])
    }
}

// MARK: - LAY-13-inset

/// Views pinned to the edges with safeAreaInset: the list starts and ends clear of them and
/// scrolls under them. The bottom one holds a field, so the keyboard's safe area moves it.
struct SafeAreaInsetDemo: View {
    @State private var text = ""
    @State private var ignoresKeyboard = false
    @FocusState private var focused: Bool

    var body: some View {
        DemoPage(title: "safeAreaInset", id: "LAY-13-inset") {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(1...40, id: \.self) { number in
                        NumberedRow(number: number)
                        Divider()
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) {
                Toggle("The screen ignores the keyboard's safe area", isOn: $ignoresKeyboard)
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurface)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.bar)
                    .accessibilityIdentifier("LAY-13-inset-top")
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 12) {
                    TextField("A field pinned to the bottom", text: $text)
                        .textFieldStyle(.roundedBorder)
                        .focused($focused)
                        .accessibilityIdentifier("LAY-13-inset-field")
                    Button("Done") {
                        focused = false
                    }
                    .accessibilityIdentifier("LAY-13-inset-done")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.bar)
                .accessibilityIdentifier("LAY-13-inset-bottom")
            }
            .ignoresSafeArea(ignoresKeyboard ? .keyboard : [], edges: .bottom)
            .background(Theme.background)
        }
    }
}

// MARK: - LAY-13-bar

/// The same two pinned views with safeAreaBar: the system blurs the list under them, the way
/// it does under its own bars.
@available(iOS 26, *)
struct SafeAreaBarDemo: View {
    @State private var filter = "All"

    var body: some View {
        DemoPage(title: "safeAreaBar", id: "LAY-13-bar") {
            List(1...40, id: \.self) { number in
                Text("\(filter == "All" ? "Order" : filter) \(number)")
            }
            .safeAreaBar(edge: .top) {
                Picker("Filter", selection: $filter) {
                    ForEach(["All", "Delivered", "Returned"], id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .accessibilityIdentifier("LAY-13-bar-top")
            }
            .safeAreaBar(edge: .bottom) {
                HStack {
                    Text("40 orders")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Export", systemImage: "square.and.arrow.up") {}
                        .buttonStyle(.glass)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .accessibilityIdentifier("LAY-13-bar-bottom")
            }
        }
    }
}
