import SwiftUI

/// The list of catalog sections. Sections that are not built yet are shown but disabled.
struct CatalogScreen: View {
    var body: some View {
        List(CatalogSections.all) { section in
            NavigationLink(value: AppRoute.section(section.code)) {
                HStack(spacing: 16) {
                    CodeChip(code: section.code)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(section.title)
                            .appFont(.bodyLarge)
                        Text("\(section.elements) elements")
                            .appFont(.bodySmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
                    Spacer()
                    if !section.built {
                        Text("Batch \(section.batch)")
                            .appFont(.bodySmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                    }
                }
                .padding(.vertical, 4)
            }
            .disabled(!section.built)
            .opacity(section.built ? 1 : 0.5)
            .listRowBackground(Theme.background)
            .accessibilityIdentifier("CATALOG-\(section.code)")
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle("Catalog")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SettingsToolbarButton() }
        .accessibilityIdentifier("CATALOG")
        .screenName("catalog")
    }
}
