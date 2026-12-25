package com.facebook.react.views.image

import android.content.Context
import android.widget.ImageView
import com.facebook.react.views.imagehelper.ImageSource

/**
 * A stand-in for React Native's image view, which is an `ImageView` that Fresco draws in, and keeps
 * the source it chose in `imageSource` (feature spec 010, rule 18).
 */
class ReactImageView(
    context: Context,
) : ImageView(context) {
    internal var imageSource: ImageSource? = null

    /**
     * Fresco's scale type, private as React Native keeps it, whose name says how the picture fills
     * the view: `center_crop` for `cover`, React Native's default.
     */
    @Suppress("unused")
    private var scaleType: Any = Named("center_crop")

    /** Sets the scale type by its name, as React Native's `resizeMode` does. */
    fun resize(name: String) {
        scaleType = Named(name)
    }

    private class Named(
        private val name: String,
    ) {
        override fun toString(): String = name
    }
}
