import SwiftUI
import UIKit

/// A family of colours a search can be narrowed to. Each product colour falls in one of them.
nonisolated enum ColorGroup: String, CaseIterable, Identifiable, Sendable {
    case black, white, neutral, red, pink, yellow, green, blue

    var id: String { rawValue }
    var label: String { rawValue.capitalized }

    var hex: UInt32 {
        switch self {
        case .black: 0x1B1B1B
        case .white: 0xF4F1EA
        case .neutral: 0xC9B79C
        case .red: 0xC0392B
        case .pink: 0xE8A0B4
        case .yellow: 0xE2B33C
        case .green: 0x4F8A5B
        case .blue: 0x3D6FB6
        }
    }

    /// True when a tick on the swatch must be dark to be seen.
    var needsDarkCheck: Bool {
        switch self {
        case .white, .neutral, .pink, .yellow: true
        case .black, .red, .green, .blue: false
        }
    }

    /// The group of a colour, from its hue, saturation and brightness.
    static func of(_ color: ProductColor) -> ColorGroup {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        UIColor(hex: color.hex).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: nil)
        let degrees = hue * 360
        if brightness < 0.25 { return .black }
        if saturation < 0.12, brightness > 0.85 { return .white }
        if saturation < 0.30 { return .neutral }
        if degrees < 15 || degrees >= 345 { return .red }
        if degrees >= 290 { return .pink }
        if degrees < 70 { return .yellow }
        if degrees < 170 { return .green }
        return .blue
    }
}

/// What the filter sheet sets. Prices are in whole dollars.
nonisolated struct SearchFilters: Equatable, Sendable {
    static let priceBounds: ClosedRange<Double> = 0...300

    var price: ClosedRange<Double> = SearchFilters.priceBounds
    var sizes: Set<String> = []
    var colors: Set<ColorGroup> = []
    var onSaleOnly = false
    var newOnly = false

    var priceIsSet: Bool { price != Self.priceBounds }

    /// How many kinds of filter are on. The sizes count as one, however many are picked.
    var activeCount: Int {
        [priceIsSet, !sizes.isEmpty, !colors.isEmpty, onSaleOnly, newOnly].filter { $0 }.count
    }

    var priceLabel: String {
        "$\(Int(price.lowerBound)) to $\(Int(price.upperBound))"
    }

    func matches(_ product: Product) -> Bool {
        let dollars = Double(product.price / 100)
        return price.contains(dollars)
            && (sizes.isEmpty || product.sizes.contains(where: sizes.contains))
            && (colors.isEmpty || product.colors.contains { colors.contains(ColorGroup.of($0)) })
            && (!onSaleOnly || product.onSale)
            && (!newOnly || product.isNew)
    }
}

nonisolated extension Product {
    /// True when every word of the query is somewhere in the product's texts.
    /// A plural finds its singular: "dresses" finds "dress".
    func matches(query: String) -> Bool {
        let words = query.lowercased().split(separator: " ")
        guard !words.isEmpty else { return true }
        let text = [name, brand, ShopData.category(categoryId).name, description, colors.map(\.name).joined(separator: ", ")]
            .joined(separator: " ")
            .lowercased()
        return words.allSatisfy { word in
            var stem = Substring(word)
            while stem.hasSuffix("s") {
                stem.removeLast()
            }
            return text.contains(stem)
        }
    }
}

nonisolated enum SearchSuggestions {
    /// Up to eight categories, brands and product names that contain what was typed.
    static func matching(_ typed: String) -> [String] {
        let needle = typed.trimmingCharacters(in: .whitespaces).lowercased()
        guard !needle.isEmpty else { return [] }
        var brands: [String] = []
        for product in ShopData.products where !brands.contains(product.brand) {
            brands.append(product.brand)
        }
        var found: [String] = []
        for candidate in ShopData.categories.map(\.name) + brands + ShopData.products.map(\.name)
            where candidate.lowercased().contains(needle) && !found.contains(candidate) {
            found.append(candidate)
        }
        return Array(found.prefix(8))
    }

    /// Every size in the shop, in the order the products first use them.
    static let allSizes: [String] = {
        var sizes: [String] = []
        for product in ShopData.products {
            for size in product.sizes where !sizes.contains(size) {
                sizes.append(size)
            }
        }
        return sizes
    }()
}
