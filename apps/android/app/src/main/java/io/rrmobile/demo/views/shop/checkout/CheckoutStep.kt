package io.rrmobile.demo.views.shop.checkout

/** The four steps of the checkout, in order. [next] is what the button says on that step. */
internal enum class CheckoutStep(val title: String, val next: String) {
    Address("Address", "Continue to delivery"),
    Delivery("Delivery", "Continue to payment"),
    Payment("Payment", "Review order"),
    Review("Review", "Place order"),
}
