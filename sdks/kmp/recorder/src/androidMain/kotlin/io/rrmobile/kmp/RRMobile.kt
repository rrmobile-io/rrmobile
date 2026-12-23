package io.rrmobile.kmp

/**
 * Not built yet on this target: the Android SDK records there, and this SDK does not call it yet.
 * The common calls do nothing, and there is no `record`.
 */
public actual object RRMobile {
    public actual fun takeFullSnapshot(isCheckout: Boolean) {}

    public actual fun setScreenName(name: String) {}

    public actual fun addCustomEvent(tag: String, payload: Any?) {}

    public actual fun addAnnotation(annotation: Annotation) {}
}
