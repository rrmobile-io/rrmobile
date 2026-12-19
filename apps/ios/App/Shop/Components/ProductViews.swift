import Kingfisher
import SwiftUI

/// A network image, loaded with Kingfisher (catalog row GFX-03). The product renders have
/// transparent backgrounds, so they sit on a soft backdrop that also shows while the image
/// loads or when it fails. It fills the space it is given; the caller sets the size.
///
/// The recorder never reads pixels. The image tells it the address the picture came from, as the
/// Android app does.
struct ShopImage: View {
    let url: URL
    var padding: CGFloat = 12

    var body: some View {
        Theme.surfaceContainerHigh
            .overlay {
                KFImage(url)
                    .fade(duration: 0.2)
                    .resizable()
                    .scaledToFit()
                    .recordingImageURL(url)
                    .padding(padding)
            }
            .clipped()
    }
}

/// A round network image with no padding, for avatars and category chips.
struct ShopAvatar: View {
    let url: URL
    let size: CGFloat

    var body: some View {
        KFImage(url)
            .fade(duration: 0.2)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .recordingImageURL(url)
            .background(Theme.surfaceContainerHighest)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}

/// The price, and the old price struck through when the product is on sale.
struct PriceText: View {
    let product: Product
    var large = false

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 6) {
            Text(formatPrice(product.price))
                .appFont(large ? .headlineSmall : .titleSmall)
                .foregroundStyle(product.onSale ? Theme.accent : Theme.onSurface)
            if let oldPrice = product.oldPrice {
                Text(formatPrice(oldPrice))
                    .appFont(.bodySmall)
                    .strikethrough()
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .accessibilityLabel("Was \(formatPrice(oldPrice))")
            }
        }
        .lineLimit(1)
        .fixedSize()
    }
}

/// A star and the average rating, such as "4.6 (128)".
struct RatingText: View {
    let rating: Double
    let count: Int

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill")
                .font(.system(size: 11))
                .foregroundStyle(Theme.accent)
            Text(String(format: "%.1f", rating) + " (\(count))")
                .appFont(.labelMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rated \(String(format: "%.1f", rating)) by \(count) people")
    }
}

/// The wishlist heart: a toggle drawn as a button (catalog row BTN-03).
struct FavoriteToggle: View {
    let productNumber: Int
    let tag: String

    @Environment(ShopState.self) private var shop

    var body: some View {
        let saved = shop.isFavorite(productNumber)
        Button {
            shop.toggleFavorite(productNumber)
        } label: {
            Image(systemName: saved ? "heart.fill" : "heart")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(saved ? Theme.accent : Theme.onSurface)
                .symbolEffect(.bounce, value: saved)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(saved ? "Remove from wishlist" : "Add to wishlist")
        .accessibilityAddTraits(saved ? .isSelected : [])
        .accessibilityIdentifier(tag)
    }
}

/// A small label in a box, such as "New" or "Sale".
struct ProductTag: View {
    let text: String
    var accent = false

    var body: some View {
        Text(text.uppercased())
            .appFont(.labelSmall)
            .tracking(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .foregroundStyle(accent ? Theme.onAccent : Theme.onPrimary)
            .background(accent ? Theme.accent : Theme.primary, in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
    }
}

/// The "New" and "Sale" tags of a product, side by side.
struct ProductTags: View {
    let product: Product

    var body: some View {
        HStack(spacing: 4) {
            if product.isNew {
                ProductTag(text: "New")
            }
            if product.onSale {
                ProductTag(text: "Sale", accent: true)
            }
        }
    }
}

/// A product in a grid or a row: photo, wishlist heart, brand, name, price and rating.
/// Tapping it opens the details screen. `from` names where the card is, so its photo can
/// grow into that screen.
struct ProductCard: View {
    let product: Product
    let from: String
    let tagPrefix: String

    var body: some View {
        NavigationLink(value: ShopRoute.details(product.number, from: from)) {
            VStack(alignment: .leading, spacing: 0) {
                ShopImage(url: product.photos[0])
                    .aspectRatio(0.8, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                    .productPhotoSource(product.number, from: from)
                    .overlay(alignment: .topLeading) {
                        ProductTags(product: product)
                            .padding(8)
                    }
                    .accessibilityLabel(product.name)
                HStack(spacing: 4) {
                    Text(product.brand.uppercased())
                        .appFont(.labelSmall)
                        .tracking(1)
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    RatingText(rating: product.rating, count: product.reviewCount)
                }
                .padding(.top, 8)
                Text(product.name)
                    .appFont(.bodyMedium)
                    .lineLimit(1)
                    .padding(.top, 2)
                PriceText(product: product)
                    .padding(.top, 2)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 0)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("\(tagPrefix)-product-\(product.number)")
        .overlay(alignment: .topTrailing) {
            FavoriteToggle(productNumber: product.number, tag: "\(tagPrefix)-favorite-\(product.number)")
        }
    }
}

/// The bag icon with the number of things in it (catalog row SRF-07).
struct BagIcon: View {
    let count: Int

    var body: some View {
        Image(systemName: "bag")
            .overlay(alignment: .topTrailing) {
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(Theme.accent, in: Capsule())
                        .offset(x: 8, y: -6)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bag, \(count) items")
    }
}

/// The bag button of a navigation bar: shows the bag tab.
struct BagToolbarButton: View {
    let tag: String

    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    var body: some View {
        Button {
            navigator.tab = .bag
        } label: {
            BagIcon(count: shop.bagCount)
        }
        .accessibilityIdentifier(tag)
    }
}

/// A section title with a "See all" link beside it.
struct SectionHeader<Destination: Hashable>: View {
    let title: String
    let destination: Destination
    let tag: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .appFont(.titleLarge)
            Spacer()
            NavigationLink(value: destination) {
                HStack(spacing: 4) {
                    Text("See all")
                    Image(systemName: "arrow.forward")
                        .font(.system(size: 12, weight: .semibold))
                }
            }
            .buttonStyle(ShopTextButtonStyle())
            .accessibilityIdentifier(tag)
        }
    }
}

/// A chip that is on or off, such as a category or a filter (catalog row SEL-07).
struct ShopChip<Leading: View>: View {
    let title: String
    let selected: Bool
    var showsCheck = false
    let action: () -> Void
    @ViewBuilder var leading: Leading

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if showsCheck, selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                }
                leading
                Text(title)
                    .appFont(.labelLarge)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .foregroundStyle(selected ? Theme.onPrimary : Theme.onSurface)
            .background(selected ? Theme.primary : Theme.background, in: Capsule())
            .overlay {
                Capsule().strokeBorder(selected ? Theme.primary : Theme.outline, lineWidth: 1)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(.easeOut(duration: 0.15), value: selected)
    }
}

extension ShopChip where Leading == EmptyView {
    init(title: String, selected: Bool, showsCheck: Bool = false, action: @escaping () -> Void) {
        self.init(title: title, selected: selected, showsCheck: showsCheck, action: action, leading: { EmptyView() })
    }
}

/// A password field that can show what was typed: a `SecureField` swapped for a `TextField`
/// (catalog row INP-08).
struct PasswordInput: View {
    let title: String
    @Binding var text: String
    let visible: Bool

    var body: some View {
        Group {
            if visible {
                TextField(title, text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } else {
                SecureField(title, text: $text)
            }
        }
    }
}

/// The eye button beside a password field.
struct PasswordEyeButton: View {
    @Binding var visible: Bool
    let tag: String
    /// Called after the switch, to give the focus back to the field that replaced the old one.
    var afterToggle: () -> Void = {}

    var body: some View {
        Button {
            visible.toggle()
            afterToggle()
        } label: {
            Image(systemName: visible ? "eye.slash" : "eye")
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.onSurfaceVariant)
        .accessibilityLabel(visible ? "Hide password" : "Show password")
        .accessibilityIdentifier(tag)
    }
}

/// A minus, a number and a plus, for a row of the bag. The number rolls as it changes
/// (catalog row ANI-02). `tag` starts the identifiers of its three parts.
struct QuantityStepper: View {
    let quantity: Int
    let tag: String
    var max = ShopState.maxQuantity
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            button("minus", label: "One less", enabled: quantity > 1) { onChange(quantity - 1) }
                .accessibilityIdentifier("\(tag)-minus")
            Text("\(quantity)")
                .appFont(.titleMedium)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(quantity)))
                .animation(.snappy, value: quantity)
                .frame(minWidth: 28)
                .accessibilityIdentifier("\(tag)-value")
            button("plus", label: "One more", enabled: quantity < max) { onChange(quantity + 1) }
                .accessibilityIdentifier("\(tag)-plus")
        }
    }

    private func button(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(Theme.onSurface)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
