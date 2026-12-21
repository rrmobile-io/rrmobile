package com.facebook.react.views.text

import android.text.Layout

/**
 * A stand-in for React Native's own class of the same name (0.89), with its members: the
 * recorder knows it by its name (feature spec 010, rule 6). The tests have no React Native.
 */
class PreparedLayout(
    val layout: Layout,
    val maximumNumberOfLines: Int,
    val verticalOffset: Float,
    val reactTags: IntArray,
    val textBreakStrategy: Int,
    val justificationMode: Int,
    val sourceText: CharSequence,
)
