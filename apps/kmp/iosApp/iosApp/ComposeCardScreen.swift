import Shared
import SwiftUI

/// Catalog row NAV-K02: a SwiftUI screen with a small Compose view between its own views. A
/// recorder has to place the Compose part at the right spot among the SwiftUI views around it.
struct ComposeCardScreen: View {
    let onClose: () -> Void
    @State private var notify = true
    @State private var volume = 0.4

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Above the card: SwiftUI")
                        .font(.headline)
                    Toggle("A SwiftUI switch", isOn: $notify)
                        .accessibilityIdentifier("NAV-K02-switch")

                    ComposeCard()
                        .frame(height: 190)
                        .accessibilityIdentifier("NAV-K02-card")

                    Text("Below the card: SwiftUI again")
                        .font(.headline)
                    Slider(value: $volume)
                        .accessibilityIdentifier("NAV-K02-slider")
                    Text("The switch and the slider are SwiftUI views. The card between them is drawn by the shared Kotlin code.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
            }
            .navigationTitle("Compose in SwiftUI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", action: onClose)
                        .accessibilityIdentifier("NAV-K02-close")
                }
            }
        }
    }
}

/// The Compose card of the shared code as a SwiftUI view.
struct ComposeCard: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        MainViewControllerKt.ComposeCardViewController()
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {}
}
