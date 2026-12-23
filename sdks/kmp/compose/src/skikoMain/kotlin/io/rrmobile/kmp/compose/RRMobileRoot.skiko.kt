package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.InternalComposeApi
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.currentComposer
import androidx.compose.runtime.remember
import androidx.compose.runtime.tooling.LocalInspectionTables
import io.rrmobile.kmp.compose.internal.RootState
import io.rrmobile.kmp.compose.internal.platformView
import io.rrmobile.kmp.internal.RecorderBridge

@Composable
public actual fun RRMobileRoot(content: @Composable () -> Unit) {
    // Compose names every composition under this point in a set it is given: that is how the
    // reader finds the trees of dialogs and popups. A set that a tool gave already is used.
    val given = LocalInspectionTables.current
    val state = remember(given) { RootState(given) }
    // The composition this is called in began before the set was given, so it is added by hand.
    @OptIn(InternalComposeApi::class)
    state.roots.tables.add(currentComposer.compositionData)
    CompositionLocalProvider(LocalInspectionTables provides state.roots.tables) {
        // A box that lays its content out as if it were not there, and draws nothing.
        Box(state.element, propagateMinConstraints = true) { content() }
    }
    state.platformView = platformView()
    DisposableEffect(state) {
        RecorderBridge.rootEntered()
        onDispose { RecorderBridge.rootLeft() }
    }
    LaunchedEffect(state) { state.run() }
}
