package io.rrmobile.demo.views.shop.signup

import android.text.method.PasswordTransformationMethod
import android.view.View

/**
 * Hides a password fully: every character is a dot as soon as it is typed. The platform's
 * PasswordTransformationMethod shows the last character for a moment when the phone's "show
 * passwords" setting is on; this one never does.
 *
 * It extends the platform's class, so the field still counts as a password field.
 */
internal object HiddenPasswordTransformationMethod : PasswordTransformationMethod() {

    private const val DOT = '•'

    override fun getTransformation(source: CharSequence, view: View): CharSequence = Dots(source)

    /** As long as [source], which is the field's live text, and all dots. */
    private class Dots(private val source: CharSequence) : CharSequence {
        override val length: Int get() = source.length

        override fun get(index: Int): Char = DOT

        override fun subSequence(startIndex: Int, endIndex: Int): CharSequence =
            Dots(source.subSequence(startIndex, endIndex))

        override fun toString(): String = DOT.toString().repeat(length)
    }
}
