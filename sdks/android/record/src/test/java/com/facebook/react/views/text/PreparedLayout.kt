package com.facebook.react.views.text

import android.text.Layout

/**
 * A stand-in for React Native's class of this name as a shrunk app has it: the class keeps its
 * name, and its members are renamed (feature spec 010, rule 6). Plain JVM tests can make no
 * Android view, so the "view" that holds it is a plain class too.
 */
class PreparedLayout(
    @JvmField val a: Layout?,
    @JvmField val b: Int,
    @JvmField val c: Float,
    @JvmField val d: IntArray,
    @JvmField val e: Int,
    @JvmField val f: Int,
)

/** A text view as a shrunk app has it: its prepared layout in a renamed field, its getText() kept. */
class ShrunkTextView(
    @JvmField var x: PreparedLayout?,
) {
    @Suppress("FunctionOnlyReturningConstant") // The recorder looks for a function of this name.
    fun getText(): CharSequence = "whole text"
}

/** A class that holds no prepared layout. */
class NoPreparedLayout(
    @JvmField val layout: Layout?,
)
