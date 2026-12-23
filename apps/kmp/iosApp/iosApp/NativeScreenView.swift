import SwiftUI

/// Catalog row NAV-21 on iOS: a screen made with SwiftUI, in front of the Compose app. It is here
/// so that a screen change that happens outside the shared app's navigation can be tested.
struct NativeScreenView: View {
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("This is a SwiftUI screen")
                    .font(.title2)
                Text("A screen of the iOS shell, started from catalog row NAV-21. Nothing on it is Compose.")
                    .foregroundStyle(.secondary)
                Button("Close this screen", action: onClose)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("NAV-21-close")
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .navigationTitle("SwiftUI screen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", action: onClose)
                        .accessibilityIdentifier("NAV-21-close-icon")
                }
            }
        }
        .accessibilityIdentifier("NAV-21-screen")
    }
}
