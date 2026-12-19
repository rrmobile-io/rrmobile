import Kingfisher
import SwiftUI

/// SHP-04: the shop's home.
///
/// For a recorder: a carousel that snaps from card to card, a row of chips that filters the
/// grid below, a row that scrolls sideways inside a page that scrolls down, a badge that
/// counts, and many network images.
struct ShopHomeScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    /// The category whose chip is on; nil for "All".
    @State private var selectedCategory: String?

    private var gridProducts: [Product] {
        ShopData.featured.filter { selectedCategory == nil || $0.categoryId == selectedCategory }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(shop.signedIn ? "Hello, \(ShopAccount.customer.firstName)." : "Hello, guest.")
                    .appFont(.headlineMedium)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .padding(.horizontal, 16)

                HeroCarousel()

                categoryChips
                    .padding(.vertical, 16)

                SectionHeader(title: "New in", destination: ShopRoute.listing(categoryId: nil), tag: "SHP-04-see-new")
                    .padding(.horizontal, 16)
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(ShopData.products.filter(\.isNew)) { product in
                            ProductCard(product: product, from: "home-new", tagPrefix: "SHP-04-new")
                                .frame(width: 150)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollIndicators(.hidden)
                .accessibilityIdentifier("SHP-04-new-in")

                PromoBanner()
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)

                SectionHeader(
                    title: selectedCategory.map { ShopData.category($0).name } ?? "For you",
                    destination: ShopRoute.listing(categoryId: selectedCategory),
                    tag: "SHP-04-see-grid"
                )
                .padding(.horizontal, 16)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 4) {
                    ForEach(gridProducts) { product in
                        ProductCard(product: product, from: "home-grid", tagPrefix: "SHP-04-grid")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .animation(.easeInOut(duration: 0.2), value: selectedCategory)
            }
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    router.openHome()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .accessibilityLabel("Leave the shop")
                .accessibilityIdentifier("SHP-04-leave")
            }
            ToolbarItem(placement: .principal) {
                ShopWordmark()
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    navigator.searchExpand = true
                    navigator.tab = .search
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .accessibilityLabel("Search")
                .accessibilityIdentifier("SHP-04-search")
                BagToolbarButton(tag: "SHP-04-bag")
            }
            SettingsToolbarButton()
        }
        .accessibilityIdentifier("SHP-04")
        .screenName("shop/home")
    }

    private var categoryChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ShopChip(title: "All", selected: selectedCategory == nil) {
                    selectedCategory = nil
                }
                .accessibilityIdentifier("SHP-04-category-all")
                ForEach(ShopData.categories) { category in
                    ShopChip(title: category.name, selected: selectedCategory == category.id) {
                        // Tapping the chip that is on goes back to "All".
                        selectedCategory = selectedCategory == category.id ? nil : category.id
                    } leading: {
                        ShopAvatar(url: DemoImages.url(category.imageSlot), size: 22)
                            .padding(.leading, -6)
                    }
                    .accessibilityIdentifier("SHP-04-category-\(category.id)")
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .accessibilityIdentifier("SHP-04-categories")
    }
}

/// Three wide cards that snap into place one at a time, with dots below (catalog row SCR-08).
private struct HeroCarousel: View {
    private struct Hero: Identifiable {
        let slot: String
        let kicker: String
        let title: String
        let categoryId: String
        var id: String { slot }
    }

    private let heroes = [
        Hero(slot: "hero-01", kicker: "New season", title: "The evening edit", categoryId: "dresses"),
        Hero(slot: "hero-02", kicker: "Carry it all", title: "Bags that work", categoryId: "bags"),
        Hero(slot: "hero-03", kicker: "Summer shade", title: "Sunglasses", categoryId: "sunglasses"),
    ]

    @State private var current: String? = "hero-01"

    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 8) {
                    ForEach(Array(heroes.enumerated()), id: \.element.id) { index, hero in
                        NavigationLink(value: ShopRoute.listing(categoryId: hero.categoryId)) {
                            card(hero)
                        }
                        .buttonStyle(.plain)
                        .containerRelativeFrame(.horizontal) { width, _ in min(width - 56, 420) }
                        .accessibilityIdentifier("SHP-04-hero-\(index)")
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $current)
            .scrollIndicators(.hidden)
            .frame(height: 240)
            .accessibilityIdentifier("SHP-04-hero")

            HStack(spacing: 6) {
                ForEach(heroes) { hero in
                    Capsule()
                        .fill(hero.id == current ? Theme.primary : Theme.outlineVariant)
                        .frame(width: hero.id == current ? 22 : 8, height: 8)
                }
            }
            .animation(.easeOut(duration: 0.2), value: current)
            .accessibilityHidden(true)
        }
    }

    private func card(_ hero: Hero) -> some View {
        Theme.surfaceContainerHigh
            .overlay {
                KFImage(DemoImages.url(hero.slot))
                    .fade(duration: 0.2)
                    .resizable()
                    .scaledToFit()
                    .recordingImageURL(DemoImages.url(hero.slot))
                    .padding(.top, 8)
                    .padding(.bottom, 56)
            }
            .overlay {
                LinearGradient(
                    stops: [.init(color: .clear, location: 0.5), .init(color: .black.opacity(0.55), location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(hero.kicker.uppercased())
                        .appFont(.labelMedium)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(hero.title)
                        .appFont(.titleLarge)
                        .foregroundStyle(.white)
                }
                .lineLimit(1)
                .padding(16)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.extraLarge, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.extraLarge, style: .continuous))
    }
}

/// The sale banner: the whole card opens the shirts.
private struct PromoBanner: View {
    var body: some View {
        NavigationLink(value: ShopRoute.listing(categoryId: "shirts")) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("MID-SEASON SALE")
                        .appFont(.labelMedium)
                        .foregroundStyle(Theme.accent)
                    Text("Up to 30% off shirts")
                        .appFont(.titleLarge)
                        .multilineTextAlignment(.leading)
                    Text("Shop the sale")
                        .appFont(.labelLarge)
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Theme.accent, in: Capsule())
                        .padding(.top, 4)
                }
                .padding(.leading, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
                ShopImage(url: DemoImages.url("banner-01"), padding: 8)
                    .frame(width: 130)
                    .accessibilityHidden(true)
            }
            .frame(height: 150)
            .foregroundStyle(Theme.onPrimary)
            .background(Theme.primary)
            .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityIdentifier("SHP-04-banner")
    }
}
