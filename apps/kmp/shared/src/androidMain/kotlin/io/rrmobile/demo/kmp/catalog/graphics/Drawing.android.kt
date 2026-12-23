package io.rrmobile.demo.kmp.catalog.graphics

import android.os.Build

internal actual val androidWithoutRenderEffects: String? =
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) Build.VERSION.RELEASE else null
