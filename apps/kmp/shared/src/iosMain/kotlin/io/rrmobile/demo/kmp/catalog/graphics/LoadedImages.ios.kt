package io.rrmobile.demo.kmp.catalog.graphics

import androidx.compose.runtime.Composable
import io.rrmobile.demo.kmp.catalog.components.TargetNotice

@Composable
internal actual fun AnimatedVectorSamples() {
    TargetNotice(what = "An animated vector drawable", why = "is an Android resource, which only Android's Compose reads")
}
