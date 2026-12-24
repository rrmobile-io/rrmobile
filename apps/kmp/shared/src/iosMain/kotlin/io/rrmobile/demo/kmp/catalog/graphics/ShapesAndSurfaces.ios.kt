package io.rrmobile.demo.kmp.catalog.graphics

import androidx.compose.runtime.Composable
import io.rrmobile.demo.kmp.catalog.components.TargetNotice

@Composable
internal actual fun ExternalSurfaceSamples() {
    TargetNotice(
        what = "AndroidExternalSurface and AndroidEmbeddedExternalSurface",
        why = "wrap Android's SurfaceView and TextureView",
    )
}
