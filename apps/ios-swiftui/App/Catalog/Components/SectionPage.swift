import SwiftUI

/// The frame of one catalog section: the navigation bar and one scrolling column of elements.
struct SectionPage<Content: View>: View {
    let title: String
    /// The section code, such as "INP". It is the column's accessibility identifier.
    let code: String
    @ViewBuilder var content: Content

    init(title: String, code: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.code = code
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier(code)
        .screenName("catalog/\(code)")
    }
}
