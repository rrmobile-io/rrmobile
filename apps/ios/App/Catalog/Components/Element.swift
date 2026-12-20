import SwiftUI

/// One catalog element: its ID, a title, and the element itself.
/// The ID, such as TXT-01, is also the accessibility identifier.
struct Element<Content: View>: View {
    let id: String
    let title: String
    var note: String?
    @ViewBuilder var content: Content

    init(id: String, title: String, note: String? = nil, @ViewBuilder content: () -> Content) {
        self.id = id
        self.title = title
        self.note = note
        self.content = content()
    }

    var body: some View {
        OfferedWidth {
            row
        }
        .padding(.vertical, 16)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(id)
        .id(id)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    private var row: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                CodeChip(code: id)
                Text(title)
                    .appFont(.titleMedium)
                    .foregroundStyle(Theme.onSurface)
            }
            if let note {
                Text(note)
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 4)
            }
            VStack(alignment: .leading, spacing: 4) {
                content
            }
            .padding(.top, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The small label that shows a section code or an element ID.
struct CodeChip: View {
    let code: String

    var body: some View {
        Text(code)
            .font(.system(.caption2, design: .monospaced, weight: .medium))
            .foregroundStyle(Theme.onPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Theme.primary, in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
    }
}

/// A quiet caption above a sample, saying which variant it shows.
struct Caption: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .appFont(.labelSmall)
            .foregroundStyle(Theme.onSurfaceVariant)
            .padding(.top, 8)
            .padding(.bottom, 2)
    }
}

/// Stands in for a row that needs a newer iOS than the one the app runs on.
struct NeedsNewerSystem: View {
    let version: String

    var body: some View {
        Label("Needs iOS \(version) or newer. This phone runs iOS \(UIDevice.current.systemVersion).", systemImage: "exclamationmark.triangle")
            .appFont(.bodySmall)
            .foregroundStyle(Theme.onSurfaceVariant)
    }
}

/// A line under a sample that reports what the sample did: a value, a count, the last action.
struct Readout: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.system(.footnote, design: .monospaced))
            .foregroundStyle(Theme.onSurfaceVariant)
            .padding(.top, 2)
    }
}

/// Takes the width it is offered, whatever its content asks for.
///
/// A sample that cannot shrink, such as a row of symbols at the largest text size, is wider
/// than the column. In a plain stack that one sample would make the column, and with it every
/// row of the section, as wide as itself. Here the sample runs past its own row's edge and the
/// other rows keep the width of the screen.
struct OfferedWidth: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let width = proposal.width ?? content.sizeThatFits(.unspecified).width
        let height = content.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width, height: nil)
        )
    }
}
