import SwiftUI

/// SHP-05: the products of one category, or all of them.
///
/// For a recorder: a grid that becomes a list, a menu, chips that filter, pull to refresh,
/// and more products that load when the end is reached.
struct ProductListingScreen: View {
    /// Nil for all products.
    let categoryId: String?

    private enum Sort: String, CaseIterable, Identifiable {
        case recommended, newest, pricelow, pricehigh, rating

        var id: String { rawValue }

        var label: String {
            switch self {
            case .recommended: "Recommended"
            case .newest: "Newest"
            case .pricelow: "Price: low to high"
            case .pricehigh: "Price: high to low"
            case .rating: "Top rated"
            }
        }
    }

    private enum ListLayout: Hashable {
        case grid, list
    }

    private static let pageSize = 8

    @State private var onSale = false
    @State private var newIn = false
    @State private var under100 = false
    @State private var sort = Sort.recommended
    @State private var layout = ListLayout.grid
    @State private var shown = pageSize

    /// Everything that matches the category and the chips, in the chosen order.
    private var matches: [Product] {
        let filtered = ShopData.products.filter { product in
            (categoryId == nil || product.categoryId == categoryId)
                && (!onSale || product.onSale)
                && (!newIn || product.isNew)
                && (!under100 || product.price < 10000)
        }
        switch sort {
        case .recommended:
            return filtered
        case .newest:
            return filtered.filter(\.isNew) + filtered.filter { !$0.isNew }
        case .pricelow:
            return filtered.sorted { $0.price < $1.price }
        case .pricehigh:
            return filtered.sorted { $0.price > $1.price }
        case .rating:
            return filtered.sorted { $0.rating > $1.rating }
        }
    }

    var body: some View {
        let matches = matches
        let visible = Array(matches.prefix(shown))
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                filterChips
                toolbarRow(count: matches.count)
                if matches.isEmpty {
                    emptyState
                } else {
                    switch layout {
                    case .grid:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12, alignment: .top)], spacing: 4) {
                            ForEach(visible) { product in
                                ProductCard(product: product, from: "listing", tagPrefix: "SHP-05")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .accessibilityIdentifier("SHP-05-grid")
                    case .list:
                        LazyVStack(spacing: 0) {
                            ForEach(visible) { product in
                                ProductRow(product: product)
                                Divider()
                            }
                        }
                        .padding(.horizontal, 16)
                        .accessibilityIdentifier("SHP-05-list")
                    }
                    if visible.count < matches.count {
                        // Reaching the end loads the next eight after a short wait.
                        ProgressView()
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .task(id: shown) {
                                try? await Task.sleep(for: .milliseconds(900))
                                if !Task.isCancelled {
                                    shown += Self.pageSize
                                }
                            }
                            .accessibilityIdentifier("SHP-05-loading-more")
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .refreshable {
            // A fake reload: the filters and the order stay, the list starts again at eight.
            try? await Task.sleep(for: .milliseconds(1200))
            shown = Self.pageSize
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle(categoryId.map { ShopData.category($0).name } ?? "All products")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                BagToolbarButton(tag: "SHP-05-bag")
            }
            SettingsToolbarButton()
        }
        .accessibilityIdentifier("SHP-05")
        .screenName("shop/listing")
    }

    private var filterChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ShopChip(title: "On sale", selected: onSale, showsCheck: true) {
                    onSale.toggle()
                    shown = Self.pageSize
                }
                .accessibilityIdentifier("SHP-05-filter-sale")
                ShopChip(title: "New in", selected: newIn, showsCheck: true) {
                    newIn.toggle()
                    shown = Self.pageSize
                }
                .accessibilityIdentifier("SHP-05-filter-new")
                ShopChip(title: "Under $100", selected: under100, showsCheck: true) {
                    under100.toggle()
                    shown = Self.pageSize
                }
                .accessibilityIdentifier("SHP-05-filter-under100")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
        .accessibilityIdentifier("SHP-05-filters")
    }

    private func toolbarRow(count: Int) -> some View {
        HStack(spacing: 4) {
            Text("\(count) items")
                .appFont(.labelLarge)
                .foregroundStyle(Theme.onSurfaceVariant)
            Spacer()
            // A menu with a picker inside it: the system draws the tick (catalog row OVL-06).
            Menu {
                Picker("Sort by", selection: $sort) {
                    ForEach(Sort.allCases) { option in
                        Text(option.label)
                            .tag(option)
                            .accessibilityIdentifier("SHP-05-sort-\(option.rawValue)")
                    }
                }
                Divider()
                Button("Reset filters and sort", systemImage: "xmark") {
                    onSale = false
                    newIn = false
                    under100 = false
                    sort = .recommended
                    shown = Self.pageSize
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 13, weight: .semibold))
                    Text(sort.label)
                        .lineLimit(1)
                }
                .appFont(.labelLarge)
                .foregroundStyle(Theme.primary)
                .padding(.vertical, 12)
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
            }
            .onChange(of: sort) { shown = Self.pageSize }
            .accessibilityIdentifier("SHP-05-sort")

            Picker("Layout", selection: $layout) {
                Image(systemName: "square.grid.2x2")
                    .accessibilityLabel("Grid")
                    .tag(ListLayout.grid)
                Image(systemName: "list.bullet")
                    .accessibilityLabel("List")
                    .tag(ListLayout.list)
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .accessibilityIdentifier("SHP-05-layout")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Text("Nothing matches.")
                .appFont(.headlineSmall)
        } description: {
            Text("Try fewer filters.")
                .appFont(.bodyLarge)
        } actions: {
            Button("Clear filters") {
                onSale = false
                newIn = false
                under100 = false
            }
            .buttonStyle(.bordered)
        }
        .padding(.top, 48)
        .accessibilityIdentifier("SHP-05-empty")
    }
}

/// A product as one row of the list layout.
private struct ProductRow: View {
    let product: Product

    var body: some View {
        HStack(spacing: 0) {
            NavigationLink(value: ShopRoute.details(product.number, from: "listing")) {
                HStack(spacing: 16) {
                    ShopImage(url: product.photos[0], padding: 6)
                        .frame(width: 96, height: 116)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                        .productPhotoSource(product.number, from: "listing")
                        .accessibilityLabel(product.name)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(product.brand.uppercased())
                            .appFont(.labelSmall)
                            .tracking(1)
                            .foregroundStyle(Theme.onSurfaceVariant)
                        Text(product.name)
                            .appFont(.titleMedium)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        PriceText(product: product)
                        RatingText(rating: product.rating, count: product.reviewCount)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("SHP-05-row-\(product.number)")
            FavoriteToggle(productNumber: product.number, tag: "SHP-05-favorite-\(product.number)")
        }
        .padding(.vertical, 12)
    }
}
