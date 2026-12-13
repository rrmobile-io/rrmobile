import Foundation

// The signed-in customer, their past orders, the stores and the checkout options. All of it is
// invented: the person, the streets, the towns and the phone number do not exist. Phone numbers
// use the 555-01xx range, which is set aside for fiction. The values are those of the Android app.

nonisolated struct Address: Hashable, Sendable {
    var fullName: String
    var street: String
    var apartment: String
    var city: String
    var region: String
    var postalCode: String
    var country: String
    var phone: String

    /// The address on three lines, as a label shows it.
    var lines: [String] {
        [
            street + (apartment.trimmingCharacters(in: .whitespaces).isEmpty ? "" : ", \(apartment)"),
            "\(city), \(region) \(postalCode)",
            country,
        ]
    }
}

nonisolated struct Customer: Sendable {
    let firstName: String
    let lastName: String
    let email: String
    let birthDate: String
    let memberSince: String
    let avatarSlot: String
    let address: Address

    var fullName: String { "\(firstName) \(lastName)" }
}

nonisolated enum OrderStatus: String, Sendable {
    case processing = "Processing"
    case shipped = "Shipped"
    case delivered = "Delivered"
    case returned = "Returned"

    var label: String { rawValue }
}

nonisolated struct Order: Identifiable, Hashable, Sendable {
    let number: String
    let date: String
    let status: OrderStatus
    let itemCount: Int
    /// In cents.
    let total: Int

    var id: String { number }
}

nonisolated struct Store: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let street: String
    let hours: String
    let openNow: Bool
    let distance: String
    let latitude: Double
    let longitude: Double
}

nonisolated enum DeliveryOption: String, CaseIterable, Identifiable, Sendable {
    case standard, express, pickUp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Standard"
        case .express: "Express"
        case .pickUp: "Pick up in store"
        }
    }

    var detail: String {
        switch self {
        case .standard: "3 to 5 working days"
        case .express: "Next working day, ordered before 8 pm"
        case .pickUp: "Ready in 2 hours at a store you choose"
        }
    }

    /// In cents.
    var price: Int {
        switch self {
        case .standard, .pickUp: 0
        case .express: 1200
        }
    }
}

/// A promo code and what it takes off the subtotal, in cents.
nonisolated struct PromoCode: Sendable {
    let code: String
    let label: String
    let discount: @Sendable (_ subtotal: Int) -> Int
}

nonisolated enum ShopAccount {
    static let customer = Customer(
        firstName: "Robin",
        lastName: "Ashby",
        email: "robin.ashby@example.com",
        birthDate: "14 March 1991",
        memberSince: "2023",
        avatarSlot: "avatar-01",
        address: Address(
            fullName: "Robin Ashby",
            street: "27 Larkfield Row",
            apartment: "Apt 4B",
            city: "Brightwater",
            region: "CA",
            postalCode: "94000",
            country: "United States",
            phone: "+1 555 0142"
        )
    )

    /// Orders placed before this session. New ones go on top while the app runs.
    static let pastOrders: [Order] = [
        Order(number: "RR-10482", date: "2 Nov 2026", status: .delivered, itemCount: 2, total: 21400),
        Order(number: "RR-10377", date: "18 Sep 2026", status: .delivered, itemCount: 1, total: 8900),
        Order(number: "RR-10251", date: "3 Jul 2026", status: .returned, itemCount: 1, total: 12900),
    ]

    /// Invented stores, placed around one point so they fit on one map.
    static let stores: [Store] = [
        Store(id: "harbour", name: "Shop Harbour Street", street: "14 Harbour Street", hours: "10:00 to 20:00", openNow: true, distance: "0.4 mi", latitude: 37.7955, longitude: -122.3937),
        Store(id: "mill", name: "Shop Mill Lane", street: "3 Mill Lane", hours: "10:00 to 19:00", openNow: true, distance: "0.9 mi", latitude: 37.7880, longitude: -122.4075),
        Store(id: "station", name: "Shop Station Square", street: "1 Station Square", hours: "09:00 to 21:00", openNow: true, distance: "1.3 mi", latitude: 37.7765, longitude: -122.3942),
        Store(id: "riverside", name: "Shop Riverside", street: "88 Riverside Walk", hours: "11:00 to 18:00", openNow: false, distance: "2.1 mi", latitude: 37.7694, longitude: -122.4862),
        Store(id: "oldtown", name: "Shop Old Town", street: "6 Chapel Yard", hours: "10:00 to 18:00", openNow: false, distance: "2.6 mi", latitude: 37.8002, longitude: -122.4378),
        Store(id: "northpark", name: "Shop North Park", street: "210 Park Avenue North", hours: "10:00 to 20:00", openNow: true, distance: "3.4 mi", latitude: 37.8044, longitude: -122.4660),
    ]

    /// Promo codes the bag accepts. The bag screen tells the user to try the first one.
    static let promoCodes: [PromoCode] = [
        PromoCode(code: "WELCOME10", label: "10% off") { subtotal in subtotal / 10 },
        PromoCode(code: "SAVE20", label: "$20 off orders over $150") { subtotal in subtotal >= 15000 ? 2000 : 0 },
    ]

    static func promoCode(_ code: String) -> PromoCode? {
        let clean = code.trimmingCharacters(in: .whitespaces).uppercased()
        return promoCodes.first { $0.code == clean }
    }

    /// Standard delivery is free over this subtotal, in cents; below it, it costs `standardFee`.
    static let freeDeliveryFrom = 10000
    static let standardFee = 495

    /// What the search bar shows before anything is typed.
    static let popularSearches = ["Corset gown", "Check shirt", "Sunglasses", "Gold earrings"]

    /// A test card that payment providers publish for testing. Never a real card.
    static let testCardNumber = "4242424242424242"
    static let testCardExpiry = "1234"
    static let testCardCVV = "123"
}
