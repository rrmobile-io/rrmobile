package io.rrmobile.android.internal

import android.view.View

/**
 * The box of a wireframe that stands for part of an Android view, such as its text or one layer
 * of its background: a rectangle in the view's own pixels. It is a [Wireframe.box], read when a
 * touch is placed.
 */
internal class ViewPart(
    val view: View,
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float,
)
