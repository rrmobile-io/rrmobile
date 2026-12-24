package io.rrmobile.android.compose.internal

import android.webkit.WebView
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.ComposeReader
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.ViewWalk

/**
 * A stand-in for the reader of the artifact `record-compose`, under the name the recorder looks
 * it up by, built with another version of the recorder: what an app has when it pairs two
 * versions. For ReaderLookupTest.
 */
class Reader : ComposeReader {
    override val version: String = "0.0.0-another"

    override fun door(
        ids: IdRegistry,
        density: Float,
        rules: PrivacyRules,
        views: ViewWalk,
        webViews: MutableMap<WebView, Boolean>,
    ): ComposeDoor = throw AssertionError("A reader of another version is not used")
}
