import SwiftUI

/// Catalog row PLC-K01: a SwiftUI view that Compose places inside its own layout. To the Compose
/// side it is a native view with no structure of its own; the native recorder has to read it.
struct SwiftUICard: View {
    @State private var liked = false
    @State private var rating = 3.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("This card is SwiftUI", systemImage: "swift")
                .font(.headline)
            Toggle("Liked", isOn: $liked)
                .accessibilityIdentifier("PLC-K01-toggle")
            Slider(value: $rating, in: 1...5, step: 1)
                .accessibilityIdentifier("PLC-K01-slider")
            Text("Rating \(Int(rating)) of 5")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityIdentifier("PLC-K01-card")
    }
}
