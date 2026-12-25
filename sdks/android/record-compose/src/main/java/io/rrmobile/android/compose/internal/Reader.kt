package io.rrmobile.android.compose.internal

import android.webkit.WebView
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.ComposeReader
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.RECORD_VERSION
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.ViewWalk

/**
 * How the recorder reaches this artifact. The recorder does not depend on it: it looks this
 * class up by its name, [ComposeReader.CLASS_NAME], when a recording starts, and makes it with
 * the constructor that takes nothing (feature spec 007, rule 40). consumer-rules.pro keeps both
 * in a shrunk app.
 */
@RRMobileInternalApi
public class Reader : ComposeReader {
    // A constant of the recorder's, so this is the version the artifact was built with.
    override val version: String = RECORD_VERSION

    override fun door(
        ids: IdRegistry,
        density: Float,
        rules: PrivacyRules,
        views: ViewWalk,
        webViews: MutableMap<WebView, Boolean>,
    ): ComposeDoor = ComposeWalker(ids, density, rules, views, webViews)
}
