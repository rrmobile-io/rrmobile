import SwiftUI

/// SHP-07: one product.
///
/// The busiest screen of the shop for a recorder: a photo pager with zoom, a video, a web view
/// in a sheet, pickers, a stepper, a part that opens and closes, a bar that stays at the
/// bottom, a snackbar with an action, and a photo that grows from the list into the screen.
struct ProductDetailsScreen: View {
    let product: Product

    @Environment(ShopState.self) private var shop

    @State private var colorIndex = 0
    @State private var size: String?
    @State private var quantity = 1
    @State private var careShown = false
    @State private var sizeGuideShown = false
    @State private var notice: ShopNotice?

    init(product: Product) {
        self.product = product
        // A product with one size has it chosen from the start.
        _size = State(initialValue: product.sizes.count == 1 ? product.sizes[0] : nil)
    }

    /// Six other products, those of the same category first.
    private var related: [Product] {
        let others = ShopData.products.filter { $0.number != product.number }
        let sorted = others.filter { $0.categoryId == product.categoryId } + others.filter { $0.categoryId != product.categoryId }
        return Array(sorted.prefix(6))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ProductPhotoPager(product: product)

                VStack(alignment: .leading, spacing: 0) {
                    ProductTags(product: product)
                        .padding(.top, 20)
                    Text(product.brand.uppercased())
                        .appFont(.labelMedium)
                        .tracking(1.5)
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .padding(.top, 8)
                    Text(product.name)
                        .appFont(.headlineMedium)
                    HStack {
                        PriceText(product: product, large: true)
                        Spacer()
                        RatingText(rating: product.rating, count: product.reviewCount)
                    }
                    .padding(.top, 8)

                    divider
                    colorPicker
                    sizePicker
                        .padding(.top, 20)
                    quantityStepper
                        .padding(.top, 20)

                    divider
                    Text("See it move")
                        .appFont(.titleMedium)
                        .padding(.bottom, 12)
                    ProductVideo()

                    divider
                    description

                    divider
                    reviews
                    divider
                }
                .padding(.horizontal, 20)

                Text("You may also like")
                    .appFont(.titleMedium)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(related) { other in
                            ProductCard(product: other, from: "details-related", tagPrefix: "SHP-07-related")
                                .frame(width: 150)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollIndicators(.hidden)
                .padding(.bottom, 24)
                .accessibilityIdentifier("SHP-07-related")
            }
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // The snackbar sits right above the bar without being part of its height, so the
            // page does not move when a message comes and goes.
            bottomBar
                .overlay(alignment: .top) {
                    ShopSnackbar(notice: $notice)
                        .alignmentGuide(.top) { $0[.bottom] }
                }
                .animation(.spring(duration: 0.3), value: notice)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                FavoriteToggle(productNumber: product.number, tag: "SHP-07-favorite")
                BagToolbarButton(tag: "SHP-07-bag")
            }
            SettingsToolbarButton()
        }
        .sheet(isPresented: $sizeGuideShown) {
            SizeGuideSheet()
                .appEnvironment()
        }
        .accessibilityIdentifier("SHP-07")
        .screenName("shop/details")
    }

    private var divider: some View {
        Rectangle()
            .fill(Theme.outlineVariant)
            .frame(height: 1)
            .padding(.vertical, 24)
    }

    // MARK: Pickers

    /// One circle per colour; one of them is always chosen (catalog row SEL-04).
    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Colour: \(product.colors[colorIndex].name)")
                .appFont(.titleMedium)
            HStack(spacing: 12) {
                ForEach(Array(product.colors.enumerated()), id: \.offset) { index, color in
                    Button {
                        colorIndex = index
                    } label: {
                        Circle()
                            .fill(color.swatch)
                            .overlay { Circle().strokeBorder(Theme.outlineVariant, lineWidth: 1) }
                            .padding(4)
                            .overlay {
                                Circle().strokeBorder(index == colorIndex ? Theme.primary : Color.clear, lineWidth: 2)
                            }
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(color.name)
                    .accessibilityAddTraits(index == colorIndex ? .isSelected : [])
                    .accessibilityIdentifier("SHP-07-color-\(index)")
                }
            }
            .accessibilityIdentifier("SHP-07-colors")
        }
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Size")
                    .appFont(.titleMedium)
                Spacer()
                Button {
                    sizeGuideShown = true
                } label: {
                    Label("Size guide", systemImage: "ruler")
                }
                .buttonStyle(ShopTextButtonStyle())
                .accessibilityIdentifier("SHP-07-size-guide-open")
            }
            FlowLayout(spacing: 8) {
                ForEach(product.sizes, id: \.self) { option in
                    let selected = option == size
                    Button {
                        size = option
                    } label: {
                        Text(option)
                            .appFont(.labelLarge)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .foregroundStyle(selected ? Theme.onPrimary : Theme.onSurface)
                            .background(
                                selected ? Theme.primary : Theme.background,
                                in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                                    .strokeBorder(selected ? Color.clear : Theme.outline, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("SHP-07-size-\(option)")
                }
            }
            .accessibilityIdentifier("SHP-07-sizes")
        }
    }

    /// The system's stepper, with the number beside it (catalog row SEL-08).
    private var quantityStepper: some View {
        Stepper(value: $quantity, in: 1...ShopState.maxQuantity) {
            HStack {
                Text("Quantity")
                    .appFont(.titleMedium)
                Spacer()
                Text("\(quantity)")
                    .appFont(.titleLarge)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(quantity)))
                    .animation(.snappy, value: quantity)
                    .padding(.trailing, 12)
                    .accessibilityIdentifier("SHP-07-quantity")
            }
        }
        .accessibilityIdentifier("SHP-07-quantity-stepper")
    }

    // MARK: Text

    private var description: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .appFont(.titleMedium)
            Text(product.description)
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurfaceVariant)
                .accessibilityIdentifier("SHP-07-description")
            // A part that opens and closes (catalog row SRF-08).
            DisclosureGroup(isExpanded: $careShown) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Self.care, id: \.self) { line in
                        Text("• " + line)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurfaceVariant)
                .padding(.top, 8)
            } label: {
                Text("Details and care")
                    .appFont(.titleSmall)
                    .foregroundStyle(Theme.onSurface)
            }
            .padding(.top, 4)
            .accessibilityIdentifier("SHP-07-description-toggle")
        }
    }

    private static let care = [
        "Our model is 177 cm tall and wears size S",
        "Machine wash cold on a gentle cycle",
        "Do not tumble dry",
        "Iron on low heat, inside out",
        "Free returns within 30 days",
    ]

    private var reviews: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Reviews")
                    .appFont(.titleMedium)
                Spacer()
                RatingText(rating: product.rating, count: product.reviewCount)
            }
            VStack(spacing: 0) {
                ForEach(Array(ShopData.reviews.enumerated()), id: \.element.id) { index, review in
                    if index > 0 {
                        Rectangle()
                            .fill(Theme.outlineVariant)
                            .frame(height: 1)
                    }
                    ReviewRow(review: review)
                }
            }
            .accessibilityIdentifier("SHP-07-reviews")
        }
    }

    // MARK: The bottom bar

    private var bottomBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Total")
                    .appFont(.labelMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Text(formatPrice(product.price * quantity))
                    .appFont(.titleLarge)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(quantity)))
                    .animation(.snappy, value: quantity)
            }
            Spacer()
            Button(action: addToBag) {
                Label("Add to bag", systemImage: "bag")
                    .appFont(.labelLarge)
                    .padding(.horizontal, 24)
                    .frame(height: 52)
                    .foregroundStyle(Theme.onPrimary)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityIdentifier("SHP-07-add")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .foregroundStyle(Theme.onSurface)
        .background {
            Theme.surfaceContainerLow
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.outlineVariant).frame(height: 1)
                }
        }
        .accessibilityIdentifier("SHP-07-bottom-bar")
    }

    private func addToBag() {
        guard let size else {
            notice = ShopNotice(message: "Choose a size first.", seconds: 2.5)
            return
        }
        let added = quantity
        let lineId = shop.addToBag(productNumber: product.number, color: product.colors[colorIndex].name, size: size, quantity: added)
        Recording.addCustomEvent("add-to-bag", payload: ["productNumber": product.number, "quantity": added])
        notice = ShopNotice(
            message: "Added \(added) × \(product.name) (\(size)) to your bag.",
            actionTitle: "Undo",
            action: { shop.takeFromBag(lineId: lineId, quantity: added) },
            seconds: 6
        )
    }
}

private struct ReviewRow: View {
    let review: Review

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                ShopAvatar(url: DemoImages.url(review.avatarSlot), size: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(review.author)
                        .appFont(.titleSmall)
                    Text(review.date)
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                Spacer()
                HStack(spacing: 1) {
                    ForEach(0..<5, id: \.self) { star in
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(star < review.rating ? Theme.accent : Theme.outlineVariant)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(review.rating) of 5 stars")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(review.title)
                    .appFont(.titleSmall)
                Text(review.body)
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
    }
}
