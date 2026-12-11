package com.example.rrmobile.compose.shop.data

import androidx.compose.runtime.Immutable

/**
 * The signed-in customer, their past orders, the stores and the checkout options. All of it is
 * invented, as the fake data rules require: the person, the streets, the towns and the phone
 * number do not exist. Phone numbers use the 555-01xx range, which is set aside for fiction.
 */

@Immutable
data class Address(
    val fullName: String,
    val street: String,
    val apartment: String,
    val city: String,
    val region: String,
    val postalCode: String,
    val country: String,
    val phone: String,
) {
    /** The address on two or three lines, as a label shows it. */
    val lines: List<String>
        get() = listOfNotNull(
            street + if (apartment.isNotBlank()) ", $apartment" else "",
            "$city, $region $postalCode",
            country,
        )
}

@Immutable
data class Customer(
    val firstName: String,
    val lastName: String,
    val email: String,
    val birthDate: String,
    val memberSince: String,
    val avatarSlot: String,
    val address: Address,
) {
    val fullName: String get() = "$firstName $lastName"
}

enum class OrderStatus(val label: String) {
    Processing("Processing"),
    Shipped("Shipped"),
    Delivered("Delivered"),
    Returned("Returned"),
}

@Immutable
data class Order(
    val number: String,
    val date: String,
    val status: OrderStatus,
    val itemCount: Int,
    /** In cents. */
    val total: Int,
)

@Immutable
data class Store(
    val id: String,
    val name: String,
    val street: String,
    val hours: String,
    val openNow: Boolean,
    val distance: String,
    val latitude: Double,
    val longitude: Double,
)

enum class DeliveryOption(
    val title: String,
    val detail: String,
    /** In cents. */
    val price: Int,
) {
    Standard("Standard", "3 to 5 working days", 0),
    Express("Express", "Next working day, ordered before 8 pm", 1200),
    PickUp("Pick up in store", "Ready in 2 hours at a store you choose", 0),
}

/** A promo code and what it takes off the subtotal, in cents. */
@Immutable
data class PromoCode(val code: String, val label: String, val discount: (subtotal: Int) -> Int)

object ShopAccount {

    val customer = Customer(
        firstName = "Robin",
        lastName = "Ashby",
        email = "robin.ashby@example.com",
        birthDate = "14 March 1991",
        memberSince = "2023",
        avatarSlot = "avatar-01",
        address = Address(
            fullName = "Robin Ashby",
            street = "27 Larkfield Row",
            apartment = "Apt 4B",
            city = "Brightwater",
            region = "CA",
            postalCode = "94000",
            country = "United States",
            phone = "+1 555 0142",
        ),
    )

    /** Orders placed before this session. New ones go on top while the app runs. */
    val pastOrders: List<Order> = listOf(
        Order(number = "RR-10482", date = "2 Nov 2026", status = OrderStatus.Delivered, itemCount = 2, total = 21400),
        Order(number = "RR-10377", date = "18 Sep 2026", status = OrderStatus.Delivered, itemCount = 1, total = 8900),
        Order(number = "RR-10251", date = "3 Jul 2026", status = OrderStatus.Returned, itemCount = 1, total = 12900),
    )

    /** Invented stores, placed around one point so they fit on one map. */
    val stores: List<Store> = listOf(
        Store("harbour", "Shop Harbour Street", "14 Harbour Street", "10:00 to 20:00", true, "0.4 mi", 37.7955, -122.3937),
        Store("mill", "Shop Mill Lane", "3 Mill Lane", "10:00 to 19:00", true, "0.9 mi", 37.7880, -122.4075),
        Store("station", "Shop Station Square", "1 Station Square", "09:00 to 21:00", true, "1.3 mi", 37.7765, -122.3942),
        Store("riverside", "Shop Riverside", "88 Riverside Walk", "11:00 to 18:00", false, "2.1 mi", 37.7694, -122.4862),
        Store("oldtown", "Shop Old Town", "6 Chapel Yard", "10:00 to 18:00", false, "2.6 mi", 37.8002, -122.4378),
        Store("northpark", "Shop North Park", "210 Park Avenue North", "10:00 to 20:00", true, "3.4 mi", 37.8044, -122.4660),
    )

    /** Promo codes the bag accepts. The bag screen tells the user to try the first one. */
    val promoCodes: List<PromoCode> = listOf(
        PromoCode("WELCOME10", "10% off") { subtotal -> subtotal / 10 },
        PromoCode("SAVE20", "$20 off orders over $150") { subtotal -> if (subtotal >= 15000) 2000 else 0 },
    )

    fun promoCode(code: String): PromoCode? = promoCodes.firstOrNull { it.code.equals(code.trim(), ignoreCase = true) }

    /** Standard delivery is free over this subtotal, in cents; below it, it costs [STANDARD_FEE]. */
    const val FREE_DELIVERY_FROM = 10000
    const val STANDARD_FEE = 495

    /** What the search bar shows before anything is typed. */
    val popularSearches: List<String> = listOf("Corset gown", "Check shirt", "Sunglasses", "Gold earrings")

    /** A test card that payment providers publish for testing. Never a real card. */
    const val TEST_CARD_NUMBER = "4242424242424242"
    const val TEST_CARD_EXPIRY = "1234"
    const val TEST_CARD_CVV = "123"
}
