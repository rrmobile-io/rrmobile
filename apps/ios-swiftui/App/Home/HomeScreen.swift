import SwiftUI

/// The first screen: the way into the shop and into the catalog.
struct HomeScreen: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("EXAMPLE APP")
                    .appFont(.labelLarge)
                    .tracking(3)
                    .foregroundStyle(Theme.accent)
                    .padding(.top, 8)
                Text("iOS,\nSwiftUI.")
                    .appFont(.displaySmall)
                    .padding(.top, 8)
                Text("Two ways to exercise the recorder: a realistic shop, and a catalog of every SwiftUI element.")
                    .appFont(.bodyLarge)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 12)

                HomeCard(
                    kicker: "REALISTIC FLOW",
                    title: "Shop",
                    caption: "Clothes, shoes and accessories. Starts at login.",
                    container: Theme.primary,
                    content: Theme.onPrimary,
                    identifier: "HOME-shop"
                ) {
                    router.openShop()
                }
                .padding(.top, 32)

                HomeCard(
                    kicker: "\(CatalogSections.all.count) SECTIONS, \(CatalogSections.elementCount) ELEMENTS",
                    title: "Catalog",
                    caption: "Every SwiftUI element, one section at a time.",
                    container: Theme.surfaceContainerHigh,
                    content: Theme.onSurface,
                    identifier: "HOME-catalog"
                ) {
                    router.path.append(.catalog)
                }
                .padding(.top, 16)

                Text("Batch 5 of 7. The shop is complete: all eleven screens, from the login to the store locator. The catalog has 12 of its 16 sections: text, text input, buttons, selection controls, surfaces, layout, lists, navigation, overlays, progress, images and graphics, and animation. Nothing is recorded yet: the iOS SDK is not built. Everything uses fake data.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.top, 24)
                    .padding(.bottom, 32)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle("rrmobile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier("HOME")
        .screenName("home")
    }
}

private struct HomeCard: View {
    let kicker: String
    let title: String
    let caption: String
    let container: Color
    let content: Color
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(kicker)
                    .appFont(.labelMedium)
                    .tracking(2)
                Text(title)
                    .appFont(.displaySmall)
                    .padding(.top, 8)
                Text(caption)
                    .appFont(.bodyMedium)
                    .multilineTextAlignment(.leading)
                    .padding(.top, 4)
                Spacer(minLength: 24)
                HStack(spacing: 4) {
                    Text("Open")
                        .appFont(.labelLarge)
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 184, alignment: .leading)
            .foregroundStyle(content)
            .background(container, in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityIdentifier(identifier)
    }
}

/// A button that shrinks a little while it is held down.
struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
