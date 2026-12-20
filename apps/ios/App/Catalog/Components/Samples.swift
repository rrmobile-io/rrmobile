import SwiftUI

/// A colored box with a short label: the thing the layout and scrolling samples move around.
struct Block: View {
    enum Tone {
        case plain, accent, strong
    }

    let label: String
    var tone: Tone = .plain

    init(_ label: String, tone: Tone = .plain) {
        self.label = label
        self.tone = tone
    }

    var body: some View {
        Text(label)
            .appFont(.labelMedium)
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
    }

    private var fill: Color {
        switch tone {
        case .plain: Theme.surfaceContainerHighest
        case .accent: Theme.accentContainer
        case .strong: Theme.primary
        }
    }

    private var foreground: Color {
        switch tone {
        case .plain: Theme.onSurface
        case .accent: Theme.onAccentContainer
        case .strong: Theme.onPrimary
        }
    }
}

extension View {
    /// Draws a dashed line around the view's layout bounds, so a sample can show where layout
    /// puts a view when that differs from where the view is drawn.
    func outlined() -> some View {
        overlay {
            Rectangle()
                .strokeBorder(Theme.outline, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .allowsHitTesting(false)
        }
    }

    /// Puts a sample on a quiet full-width band, so the space it leaves empty can be seen.
    func stage(alignment: Alignment = .leading) -> some View {
        padding(8)
            .frame(maxWidth: .infinity, alignment: alignment)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
    }
}

/// A box of a fixed height that holds a sample which scrolls by itself.
///
/// Unlike `Embedded` it leaves scrolling on: the sample scrolls inside the section's own
/// scrolling column. The content sits in an overlay, so its width never reaches the column.
struct ScrollBox<Content: View>: View {
    let height: CGFloat
    @ViewBuilder var content: Content

    init(height: CGFloat, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }

    var body: some View {
        Color.clear
            .frame(height: height)
            .overlay {
                content
            }
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}

/// One numbered line for a sample that needs many rows.
struct NumberedRow: View {
    let number: Int
    var text = "Row"

    var body: some View {
        HStack {
            Text("\(text) \(number)")
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurface)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

/// A button that opens a screen over the whole app: a tab view, a split view or a navigation
/// stack of its own, none of which can be pushed onto the app's stack.
struct CoverButton<Cover: View>: View {
    let title: String
    /// The accessibility identifier of the button.
    let id: String
    @ViewBuilder var cover: () -> Cover

    @State private var shown = false

    init(_ title: String, id: String, @ViewBuilder cover: @escaping () -> Cover) {
        self.title = title
        self.id = id
        self.cover = cover
    }

    var body: some View {
        Button(title) {
            shown = true
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier(id)
        .fullScreenCover(isPresented: $shown) {
            cover()
                .catalogTint()
                .appEnvironment()
        }
    }
}

/// The button that closes a cover. `close` comes from the cover's root: inside a navigation
/// stack the environment's own dismiss action would go back one screen instead.
struct CloseCoverButton: ToolbarContent {
    let id: String
    let close: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Close", systemImage: "xmark", action: close)
                .accessibilityIdentifier("\(id)-close")
        }
    }
}
